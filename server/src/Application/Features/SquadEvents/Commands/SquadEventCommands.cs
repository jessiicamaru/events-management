using HabitTracker.Application.Common;
using HabitTracker.Application.Features.SquadEvents.Events;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.SquadEvents.Commands
{
    public enum SquadEventOutcome
    {
        Done,

        /// <summary>No such event, or the caller is not an approved member of its squad — the same answer, so a stranger learns nothing.</summary>
        NotFound,

        /// <summary>A member, but not the squad's leader.</summary>
        Forbidden,

        /// <summary>The fields cannot be saved; <see cref="SquadEventResult.Error"/> says why.</summary>
        Invalid,
    }

    /// <param name="Id">The event created, or acted on.</param>
    /// <param name="AwardedXp">What a check-in granted, or an undo refunded.</param>
    public sealed record SquadEventResult(SquadEventOutcome Outcome, Guid? Id = null, string? Error = null, int AwardedXp = 0)
    {
        public static SquadEventResult Invalid(string error) => new(SquadEventOutcome.Invalid, Error: error);
    }

    /// <summary>
    /// A task as the leader lists it: an existing one by its id (keeping who ticked it), or a new
    /// one. The same fields a personal event's task has.
    /// </summary>
    public sealed record SquadEventTaskInput(
        Guid? Id,
        string Title,
        string? Description = null,
        Priority Priority = Priority.Medium,
        int? EstimatedMinutes = null);

    /// <summary>The fields a squad event is created or replaced with.</summary>
    public abstract class SquadEventFields
    {
        /// <summary>Who is asking; stamped by the endpoint from the token.</summary>
        public string CallerUserId { get; set; } = string.Empty;

        public string Title { get; set; } = string.Empty;
        public DateTime StartTime { get; set; }
        public DateTime EndTime { get; set; }
        public string? RecurrenceRule { get; set; }
        public Guid? CategoryId { get; set; }
        public List<int>? ReminderMinutesBefore { get; set; }

        /// <summary>The event's tasks, in order. Null on an update keeps them as they are.</summary>
        public List<SquadEventTaskInput>? Tasks { get; set; }

        internal DateTime StartUtc => RecurrenceExceptions.ToUtc(StartTime);
        internal DateTime EndUtc => RecurrenceExceptions.ToUtc(EndTime);
        internal string? Rule => string.IsNullOrWhiteSpace(RecurrenceRule) ? null : RecurrenceRule.Trim();
    }

    /// <summary>
    /// Adds an event to a squad's calendar. Only the squad's leader may: the calendar is the
    /// squad's, and everyone in it takes part in every event.
    /// </summary>
    public class CreateSquadEventCommand : SquadEventFields, IRequest<SquadEventResult>
    {
        public Guid SquadId { get; set; }
    }

    /// <summary>
    /// Replaces an event's fields — for a series, every session of it. Only the squad's leader
    /// may. Check-ins are filed by day, so moving a series to another hour keeps
    /// them; moving a single session to another day takes its check-ins along.
    /// </summary>
    public class UpdateSquadEventCommand : SquadEventFields, IRequest<SquadEventResult>
    {
        public Guid EventId { get; set; }
    }

    /// <summary>
    /// Deletes an event, or with <see cref="OccurrenceDate"/> takes one day off a series. Only
    /// the squad's leader may. XP already granted for it stays: it was earned.
    /// </summary>
    public record DeleteSquadEventCommand(string CallerUserId, Guid EventId, DateOnly? OccurrenceDate = null)
        : IRequest<SquadEventResult>;

    /// <summary>The caller marks their part of one session as done. Any approved member may, once per session.</summary>
    public record CheckInSquadEventCommand(string CallerUserId, Guid EventId, DateOnly OccurrenceDate)
        : IRequest<SquadEventResult>;

    /// <summary>The caller takes their check-in back, and the XP it granted with it.</summary>
    public record UndoSquadEventCheckInCommand(string CallerUserId, Guid EventId, DateOnly OccurrenceDate)
        : IRequest<SquadEventResult>;

    /// <summary>
    /// The caller ticks one of the event's tasks for one session, or takes the tick back. Any
    /// approved member may, for themselves; it grants no XP and does not mark the session done.
    /// </summary>
    public record SetSquadEventTaskCheckCommand(string CallerUserId, Guid EventId, Guid TaskId, DateOnly OccurrenceDate, bool Done)
        : IRequest<SquadEventResult>;

    public class SquadEventCommandHandlers :
        IRequestHandler<CreateSquadEventCommand, SquadEventResult>,
        IRequestHandler<UpdateSquadEventCommand, SquadEventResult>,
        IRequestHandler<DeleteSquadEventCommand, SquadEventResult>,
        IRequestHandler<CheckInSquadEventCommand, SquadEventResult>,
        IRequestHandler<UndoSquadEventCheckInCommand, SquadEventResult>,
        IRequestHandler<SetSquadEventTaskCheckCommand, SquadEventResult>
    {
        /// <summary>Tasks an event may list.</summary>
        public const int MaxTasks = 20;

        public const int MaxTaskTitleLength = 200;

        public const int MaxTaskDescriptionLength = 1000;

        /// <summary>The longest a task may be estimated to take: a day.</summary>
        public const int MaxTaskMinutes = 24 * 60;

        private readonly ISquadEventRepository _events;
        private readonly ISquadRepository _squads;
        private readonly IEventCategoryRepository _categories;
        private readonly IUserRepository _users;
        private readonly IUnitOfWork _unitOfWork;
        private readonly IPublisher _publisher;
        private readonly TimeProvider _clock;

        public SquadEventCommandHandlers(
            ISquadEventRepository events,
            ISquadRepository squads,
            IEventCategoryRepository categories,
            IUserRepository users,
            IUnitOfWork unitOfWork,
            IPublisher publisher,
            TimeProvider clock)
        {
            _events = events;
            _squads = squads;
            _categories = categories;
            _users = users;
            _unitOfWork = unitOfWork;
            _publisher = publisher;
            _clock = clock;
        }

        public async Task<SquadEventResult> Handle(CreateSquadEventCommand request, CancellationToken cancellationToken)
        {
            var membership = await _squads.GetMembershipAsync(request.SquadId, request.CallerUserId);
            if (!SquadAccess.CanRead(membership)) return new(SquadEventOutcome.NotFound);
            if (!SquadAccess.CanManage(membership)) return new(SquadEventOutcome.Forbidden);

            var problem = await ProblemAsync(request, request.SquadId);
            if (problem != null) return SquadEventResult.Invalid(problem);

            var now = _clock.GetUtcNow().UtcDateTime;
            var squadEvent = new SquadEvent
            {
                SquadId = request.SquadId,
                CreatedByUserId = request.CallerUserId,
                CreatedAt = now,
                UpdatedAt = now,
            };
            Apply(squadEvent, request);
            await _unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                await _events.AddAsync(squadEvent);
                if (request.Tasks is { Count: > 0 } tasks) await _events.ReplaceTasksAsync(squadEvent.Id, TasksOf(tasks));
                return true;
            }, cancellationToken);

            await _publisher.Publish(new SquadCalendarUpdatedEvent(request.SquadId), cancellationToken);
            return new(SquadEventOutcome.Done, squadEvent.Id);
        }

        public async Task<SquadEventResult> Handle(UpdateSquadEventCommand request, CancellationToken cancellationToken)
        {
            var (squadEvent, refusal) = await ForManagerAsync(request.EventId, request.CallerUserId);
            if (refusal != null) return refusal;

            var problem = await ProblemAsync(request, squadEvent!.SquadId);
            if (problem != null) return SquadEventResult.Invalid(problem);

            var oldDay = SquadEventRules.LocalDate(squadEvent.StartTime);
            var staysSingle = squadEvent.RecurrenceRule == null && request.Rule == null;

            await _unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                Apply(squadEvent, request);
                squadEvent.UpdatedAt = _clock.GetUtcNow().UtcDateTime;
                await _events.UpdateAsync(squadEvent);

                if (request.Tasks != null) await _events.ReplaceTasksAsync(squadEvent.Id, TasksOf(request.Tasks));

                // A single session moved to another day is still that session: who did it goes along.
                var newDay = SquadEventRules.LocalDate(squadEvent.StartTime);
                if (staysSingle && newDay != oldDay)
                {
                    await _events.MoveCheckInsAsync(squadEvent.Id, oldDay, newDay);
                    await _events.MoveTaskChecksAsync(squadEvent.Id, oldDay, newDay);
                }
                return true;
            }, cancellationToken);

            await _publisher.Publish(new SquadCalendarUpdatedEvent(squadEvent.SquadId), cancellationToken);
            return new(SquadEventOutcome.Done, squadEvent.Id);
        }

        public async Task<SquadEventResult> Handle(DeleteSquadEventCommand request, CancellationToken cancellationToken)
        {
            var (squadEvent, refusal) = await ForManagerAsync(request.EventId, request.CallerUserId);
            if (refusal != null) return refusal;

            if (request.OccurrenceDate is { } day && squadEvent!.RecurrenceRule != null)
            {
                var session = SquadEventRules.SessionOn(squadEvent, day);
                if (session == null) return SquadEventResult.Invalid("The event has no session that day.");

                SquadEventRules.SkipDay(squadEvent, session);
                squadEvent.UpdatedAt = _clock.GetUtcNow().UtcDateTime;
                await _events.UpdateAsync(squadEvent);
            }
            else
            {
                await _events.DeleteAsync(squadEvent!);
            }

            await _publisher.Publish(new SquadCalendarUpdatedEvent(squadEvent.SquadId), cancellationToken);
            return new(SquadEventOutcome.Done, squadEvent.Id);
        }

        public async Task<SquadEventResult> Handle(CheckInSquadEventCommand request, CancellationToken cancellationToken)
        {
            var (squadEvent, refusal) = await ForMemberAsync(request.EventId, request.CallerUserId);
            if (refusal != null) return refusal;

            if (SquadEventRules.SessionOn(squadEvent!, request.OccurrenceDate) == null)
            {
                return SquadEventResult.Invalid("The event has no session that day.");
            }
            var membership = await _squads.GetMembershipAsync(squadEvent!.SquadId, request.CallerUserId);
            switch (SquadEventRules.CheckInWindow(request.OccurrenceDate, membership!.JoinedAt, _clock.GetUtcNow().UtcDateTime))
            {
                case CheckInWindow.NotYet: return SquadEventResult.Invalid("That session has not happened yet.");
                case CheckInWindow.BeforeJoining: return SquadEventResult.Invalid("That session was before you joined the squad.");
                case CheckInWindow.Closed:
                    return SquadEventResult.Invalid($"A session can be checked in to for {SquadEventRules.CheckInDays} days after it.");
            }

            var checkIn = new SquadEventCheckIn
            {
                SquadEventId = squadEvent!.Id,
                UserId = request.CallerUserId,
                OccurrenceDate = request.OccurrenceDate,
                CompletedAt = _clock.GetUtcNow().UtcDateTime,
                AwardedXp = XpRules.BaseXp,
            };

            // The row first: it is what makes a second tap harmless, and XP follows only once
            // it is in. Both, or neither.
            var added = await _unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                if (!await _events.TryAddCheckInAsync(checkIn)) return false;
                await XpLedger.ApplyAsync(_users, _squads, request.CallerUserId, checkIn.AwardedXp, XpSource.SquadCheckIn(checkIn.Id));
                return true;
            }, cancellationToken);

            if (added) await _publisher.Publish(new SquadCalendarUpdatedEvent(squadEvent.SquadId), cancellationToken);
            return new(SquadEventOutcome.Done, squadEvent.Id, AwardedXp: added ? checkIn.AwardedXp : 0);
        }

        public async Task<SquadEventResult> Handle(UndoSquadEventCheckInCommand request, CancellationToken cancellationToken)
        {
            var (squadEvent, refusal) = await ForMemberAsync(request.EventId, request.CallerUserId);
            if (refusal != null) return refusal;

            var checkIn = await _events.GetCheckInAsync(squadEvent!.Id, request.CallerUserId, request.OccurrenceDate);
            // Nothing to take back is not an error: a second tap, or another device got there first.
            if (checkIn == null) return new(SquadEventOutcome.Done, squadEvent.Id);

            await _unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                await _events.DeleteCheckInAsync(checkIn);
                await XpLedger.ApplyAsync(_users, _squads, request.CallerUserId, -checkIn.AwardedXp, XpSource.SquadCheckIn(checkIn.Id));
                return true;
            }, cancellationToken);

            await _publisher.Publish(new SquadCalendarUpdatedEvent(squadEvent.SquadId), cancellationToken);
            return new(SquadEventOutcome.Done, squadEvent.Id, AwardedXp: checkIn.AwardedXp);
        }

        public async Task<SquadEventResult> Handle(SetSquadEventTaskCheckCommand request, CancellationToken cancellationToken)
        {
            var (squadEvent, refusal) = await ForMemberAsync(request.EventId, request.CallerUserId);
            if (refusal != null) return refusal;

            // The task must be this event's: a tick filed under another event's task would show there.
            var tasks = await _events.GetTasksAsync(new[] { squadEvent!.Id });
            if (tasks.All(t => t.Id != request.TaskId)) return new(SquadEventOutcome.NotFound);

            // Any session, the coming ones included, as a personal event's tasks are: a tick
            // grants nothing, so there is nothing to claim early — unlike a check-in.
            if (SquadEventRules.SessionOn(squadEvent, request.OccurrenceDate) == null)
            {
                return SquadEventResult.Invalid("The event has no session that day.");
            }

            var existing = await _events.GetTaskCheckAsync(request.TaskId, request.CallerUserId, request.OccurrenceDate);
            var changed = false;
            if (request.Done && existing == null)
            {
                // False when a second tap or another device got there first: already ticked.
                changed = await _events.TryAddTaskCheckAsync(new SquadEventTaskCheck
                {
                    SquadEventTaskId = request.TaskId,
                    UserId = request.CallerUserId,
                    OccurrenceDate = request.OccurrenceDate,
                    CheckedAt = _clock.GetUtcNow().UtcDateTime,
                });
            }
            else if (!request.Done && existing != null)
            {
                await _events.DeleteTaskCheckAsync(existing);
                changed = true;
            }

            if (changed) await _publisher.Publish(new SquadCalendarUpdatedEvent(squadEvent.SquadId), cancellationToken);
            return new(SquadEventOutcome.Done, squadEvent.Id);
        }

        private static IReadOnlyList<SquadEventTaskFields> TasksOf(IEnumerable<SquadEventTaskInput> tasks) =>
            tasks.Select(t => new SquadEventTaskFields(
                t.Id,
                t.Title.Trim(),
                string.IsNullOrWhiteSpace(t.Description) ? null : t.Description.Trim(),
                t.Priority,
                t.EstimatedMinutes)).ToList();

        /// <summary>The event, when the caller is an approved member of its squad.</summary>
        private async Task<(SquadEvent? Event, SquadEventResult? Refusal)> ForMemberAsync(Guid eventId, string callerUserId)
        {
            var squadEvent = await _events.GetByIdAsync(eventId);
            if (squadEvent == null) return (null, new(SquadEventOutcome.NotFound));

            var membership = await _squads.GetMembershipAsync(squadEvent.SquadId, callerUserId);
            return SquadAccess.CanRead(membership) ? (squadEvent, null) : (null, new(SquadEventOutcome.NotFound));
        }

        /// <summary>
        /// The event, when the caller leads its squad. The calendar is the squad's, so making an
        /// event gives a member no more say over it than anyone else — it used to let its creator
        /// change it for everybody.
        /// </summary>
        private async Task<(SquadEvent? Event, SquadEventResult? Refusal)> ForManagerAsync(Guid eventId, string callerUserId)
        {
            var squadEvent = await _events.GetByIdAsync(eventId);
            if (squadEvent == null) return (null, new(SquadEventOutcome.NotFound));

            var membership = await _squads.GetMembershipAsync(squadEvent.SquadId, callerUserId);
            if (!SquadAccess.CanRead(membership)) return (null, new(SquadEventOutcome.NotFound));

            // Decided from the caller's stored role, never from who the event says made it.
            return SquadAccess.CanManage(membership) ? (squadEvent, null) : (null, new(SquadEventOutcome.Forbidden));
        }

        private async Task<string?> ProblemAsync(SquadEventFields fields, Guid squadId)
        {
            var problem = SquadEventRules.Problem(fields.Title, fields.StartUtc, fields.EndUtc, fields.Rule);
            if (problem != null) return problem;

            if (fields.Tasks is { } tasks)
            {
                if (tasks.Count > MaxTasks) return $"An event can have at most {MaxTasks} tasks.";
                if (tasks.Any(t => string.IsNullOrWhiteSpace(t.Title) || t.Title.Trim().Length > MaxTaskTitleLength))
                {
                    return $"Every task needs a title of at most {MaxTaskTitleLength} characters.";
                }
                if (tasks.Any(t => t.Description?.Trim().Length > MaxTaskDescriptionLength))
                {
                    return $"A task's description can be at most {MaxTaskDescriptionLength} characters.";
                }
                if (tasks.Any(t => !Enum.IsDefined(t.Priority)))
                {
                    return "A task's difficulty must be low, medium or high.";
                }
                if (tasks.Any(t => t.EstimatedMinutes is < 1 or > MaxTaskMinutes))
                {
                    return $"A task's estimate must be between 1 and {MaxTaskMinutes} minutes.";
                }
            }

            if (fields.CategoryId is { } categoryId)
            {
                // Only this squad's own categories: a personal one would show one member's
                // label on everybody's calendar, another squad's would leak its name.
                var category = await _categories.GetByIdAsync(categoryId);
                if (category == null || category.SquadId != squadId) return "Pick one of the squad's own categories.";
            }
            return null;
        }

        private static void Apply(SquadEvent squadEvent, SquadEventFields fields)
        {
            squadEvent.Title = fields.Title.Trim();
            squadEvent.StartTime = fields.StartUtc;
            squadEvent.EndTime = fields.EndUtc;
            squadEvent.CategoryId = fields.CategoryId;
            squadEvent.ReminderMinutesBefore = ReminderOptions.Normalise(fields.ReminderMinutesBefore);

            if (squadEvent.RecurrenceRule != fields.Rule)
            {
                // A different rule makes different days; the old list of skipped days no longer applies.
                squadEvent.RecurrenceExceptionDates = null;
            }
            squadEvent.RecurrenceRule = fields.Rule;
        }
    }
}
