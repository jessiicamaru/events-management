using HabitTracker.Application.Features.SquadEvents;
using HabitTracker.Application.Features.SquadEvents.Commands;
using HabitTracker.Application.Features.SquadEvents.Queries;
using HabitTracker.Web.Infrastructure;
using MediatR;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.HttpResults;
using Microsoft.AspNetCore.Routing;
using System.Security.Claims;

namespace HabitTracker.Web.Endpoints.V1;

/// <summary>The fields of a squad event, as the app sends them.</summary>
public sealed record SquadEventRequest(
    string Title,
    DateTime StartTime,
    DateTime EndTime,
    string? RecurrenceRule,
    Guid? CategoryId,
    List<int>? ReminderMinutesBefore,
    Guid? SquadId = null,
    List<SquadEventTaskInput>? Tasks = null);

/// <summary>What changed, and the XP a check-in granted or an undo refunded.</summary>
public sealed record SquadEventActionDto(Guid Id, int AwardedXp);

/// <summary>
/// A squad's own calendar: events every approved member sees and each does their part of.
/// <c>/api/v1/squad-events</c>.
/// </summary>
public class SquadEvents : EndpointGroupBase
{
    public override string GroupName => "squad-events";

    public override void Map(RouteGroupBuilder groupBuilder)
    {
        groupBuilder.RequireAuthorization();
        groupBuilder.MapGet("", GetSessions);
        groupBuilder.MapPost("", Create);
        groupBuilder.MapPut("{id:guid}", Update);
        groupBuilder.MapDelete("{id:guid}", Delete);
        groupBuilder.MapPost("{id:guid}/check-ins/{date}", CheckIn);
        groupBuilder.MapDelete("{id:guid}/check-ins/{date}", UndoCheckIn);
        groupBuilder.MapPost("{id:guid}/tasks/{taskId:guid}/checks/{date}", CheckTask);
        groupBuilder.MapDelete("{id:guid}/tasks/{taskId:guid}/checks/{date}", UncheckTask);
    }

    /// <summary>Every session in [from, to) on the caller's squads' calendars, or one squad's.</summary>
    public async Task<Results<Ok<IReadOnlyList<SquadEventSessionDto>>, ProblemHttpResult, UnauthorizedHttpResult>> GetSessions(
        ISender sender, ClaimsPrincipal user, DateTime from, DateTime to, Guid? squadId)
    {
        var userId = user.FindFirstValue(ClaimTypes.NameIdentifier);
        if (userId == null) return TypedResults.Unauthorized();

        if (to <= from || to - from > TimeSpan.FromDays(SquadEventRules.MaxRangeDays))
        {
            return TypedResults.Problem(statusCode: StatusCodes.Status400BadRequest,
                detail: $"The range must be positive and at most {SquadEventRules.MaxRangeDays} days.");
        }

        return TypedResults.Ok(await sender.Send(new GetSquadEventsQuery(userId, from, to, squadId)));
    }

    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> Create(
        ISender sender, ClaimsPrincipal user, SquadEventRequest request) =>
        Run(user, userId => sender.Send(Fill(new CreateSquadEventCommand { SquadId = request.SquadId ?? Guid.Empty }, request, userId)));

    /// <summary>Replaces the event's fields — for a series, every session of it.</summary>
    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> Update(
        Guid id, ISender sender, ClaimsPrincipal user, SquadEventRequest request) =>
        Run(user, userId => sender.Send(Fill(new UpdateSquadEventCommand { EventId = id }, request, userId)));

    /// <summary>Deletes the event, or with <paramref name="occurrenceDate"/> one day of a series.</summary>
    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> Delete(
        Guid id, ISender sender, ClaimsPrincipal user, DateOnly? occurrenceDate) =>
        Run(user, userId => sender.Send(new DeleteSquadEventCommand(userId, id, occurrenceDate)));

    /// <summary>The caller has done the session on <paramref name="date"/> ("yyyy-MM-dd", the session's occurrenceDate).</summary>
    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> CheckIn(
        Guid id, DateOnly date, ISender sender, ClaimsPrincipal user) =>
        Run(user, userId => sender.Send(new CheckInSquadEventCommand(userId, id, date)));

    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> UndoCheckIn(
        Guid id, DateOnly date, ISender sender, ClaimsPrincipal user) =>
        Run(user, userId => sender.Send(new UndoSquadEventCheckInCommand(userId, id, date)));

    /// <summary>The caller has done task <paramref name="taskId"/> at the session on <paramref name="date"/>.</summary>
    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> CheckTask(
        Guid id, Guid taskId, DateOnly date, ISender sender, ClaimsPrincipal user) =>
        Run(user, userId => sender.Send(new SetSquadEventTaskCheckCommand(userId, id, taskId, date, Done: true)));

    public Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> UncheckTask(
        Guid id, Guid taskId, DateOnly date, ISender sender, ClaimsPrincipal user) =>
        Run(user, userId => sender.Send(new SetSquadEventTaskCheckCommand(userId, id, taskId, date, Done: false)));

    /// <summary>The caller comes from the token, never from the body.</summary>
    private static T Fill<T>(T command, SquadEventRequest request, string userId) where T : SquadEventFields
    {
        command.CallerUserId = userId;
        command.Title = request.Title;
        command.StartTime = request.StartTime;
        command.EndTime = request.EndTime;
        command.RecurrenceRule = request.RecurrenceRule;
        command.CategoryId = request.CategoryId;
        command.ReminderMinutesBefore = request.ReminderMinutesBefore;
        command.Tasks = request.Tasks;
        return command;
    }

    /// <summary>404 for a stranger (and a missing event), 403 for a member who is not the leader, 400 with the reason for bad fields.</summary>
    private static async Task<Results<Ok<SquadEventActionDto>, NotFound, ForbidHttpResult, ProblemHttpResult, UnauthorizedHttpResult>> Run(
        ClaimsPrincipal user, Func<string, Task<SquadEventResult>> action)
    {
        var userId = user.FindFirstValue(ClaimTypes.NameIdentifier);
        if (userId == null) return TypedResults.Unauthorized();

        var result = await action(userId);
        return result.Outcome switch
        {
            SquadEventOutcome.Done => TypedResults.Ok(new SquadEventActionDto(result.Id!.Value, result.AwardedXp)),
            SquadEventOutcome.NotFound => TypedResults.NotFound(),
            SquadEventOutcome.Forbidden => TypedResults.Forbid(),
            _ => TypedResults.Problem(statusCode: StatusCodes.Status400BadRequest, detail: result.Error),
        };
    }
}
