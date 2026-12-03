using HabitTracker.Application.Features.Assistant.Queries;
using HabitTracker.Application.Features.Assistant.Scheduling;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Events.Commands;
using HabitTracker.Application.Features.Habits.Commands;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Assistant.Commands
{
    public enum ProposalActionOutcome
    {
        Done,

        /// <summary>No such proposal for this user.</summary>
        NotFound,

        /// <summary>Already added, dismissed or undone — the card is out of date.</summary>
        AlreadyResolved,

        /// <summary>Undo refused: a day of the created event already holds the user's own state.</summary>
        HasActivity,

        /// <summary>The calendar refused the change, e.g. the category is no longer the user's.</summary>
        Refused,

        /// <summary>
        /// The session changed since the proposal was made — moved, deleted, ticked off — so the
        /// card no longer describes it.
        /// </summary>
        Stale,
    }

    public sealed record ProposalActionResult(ProposalActionOutcome Outcome, AssistantProposalDto? Proposal = null);

    /// <summary>
    /// The user tapped the card's button: makes the change the proposal describes, through the
    /// app's own commands, so it is validated and reaches Google like any edit in the calendar.
    /// </summary>
    /// <remarks>
    /// <list type="bullet">
    /// <item>Create: a new habit if it names none, then its repeating event.</item>
    /// <item>Move / delete: one session, always as "this occurrence" — for an event that does
    /// not repeat that is the event itself, and it never reaches the rest of a series. The
    /// session is looked up again first and the change refused (<see cref="ProposalActionOutcome.Stale"/>)
    /// if it is no longer what the card shows.</item>
    /// </list>
    /// </remarks>
    public record ApplyAssistantProposalCommand(string UserId, Guid ProposalId) : IRequest<ProposalActionResult>;

    public class ApplyAssistantProposalCommandHandler : IRequestHandler<ApplyAssistantProposalCommand, ProposalActionResult>
    {
        private readonly IAssistantRepository _repository;
        private readonly IEventRepository _events;
        private readonly ISender _sender;
        private readonly IUnitOfWork _unitOfWork;
        private readonly TimeProvider _clock;

        public ApplyAssistantProposalCommandHandler(
            IAssistantRepository repository, IEventRepository events, ISender sender, IUnitOfWork unitOfWork, TimeProvider clock)
        {
            _repository = repository;
            _events = events;
            _sender = sender;
            _unitOfWork = unitOfWork;
            _clock = clock;
        }

        public async Task<ProposalActionResult> Handle(ApplyAssistantProposalCommand request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            var proposal = await _repository.GetProposalAsync(request.ProposalId, request.UserId);
            if (proposal == null) return new(ProposalActionOutcome.NotFound);
            if (proposal.Status != AssistantProposalStatus.Pending) return new(ProposalActionOutcome.AlreadyResolved, AssistantProposalDto.From(proposal));

            if (proposal.Kind != AssistantProposalKind.Create)
            {
                var change = SessionChange.FromJson(proposal.PayloadJson);
                var session = await ProposalSessions.FindAsync(_sender, request.UserId, change, cancellationToken);
                if (!change.StillDescribes(session)) return new(ProposalActionOutcome.Stale, AssistantProposalDto.From(proposal));
            }

            try
            {
                await _unitOfWork.ExecuteInTransactionAsync(
                    () => proposal.Kind switch
                    {
                        AssistantProposalKind.Move => MoveAsync(proposal, request.UserId, cancellationToken),
                        AssistantProposalKind.Delete => DeleteAsync(proposal, request.UserId, cancellationToken),
                        _ => CreateAsync(proposal, request.UserId, cancellationToken),
                    },
                    cancellationToken);
            }
            catch (ApplyRefused)
            {
                return new(ProposalActionOutcome.Refused);
            }

            return new(ProposalActionOutcome.Done, AssistantProposalDto.From(proposal));
        }

        private async Task<bool> CreateAsync(AssistantProposal proposal, string userId, CancellationToken cancellationToken)
        {
            var plan = ScheduleProposal.FromJson(proposal.PayloadJson);
            var start = SchedulePlanner.ToUtc(plan.First, plan.Start, StreakCalculator.DefaultDayBoundaryOffset);
            var duration = TimeSpan.FromMinutes(plan.DurationMinutes);

            var habitId = plan.HabitId;
            Guid? createdHabitId = null;
            if (habitId == null)
            {
                habitId = createdHabitId = await _sender.Send(new CreateHabitCommand
                {
                    Name = plan.Title,
                    TargetDays = plan.Days.ToList(),
                    CategoryId = plan.CategoryId,
                    UserId = userId,
                }, cancellationToken);
                if (habitId == null) throw new ApplyRefused();
            }

            var eventId = await _sender.Send(new CreateEventCommand
            {
                Title = plan.Title,
                StartTime = start,
                EndTime = start + duration,
                HabitId = habitId.Value.ToString(),
                TargetDuration = duration,
                CategoryId = plan.CategoryId,
                RecurrenceRule = plan.RecurrenceRule,
                ReminderMinutesBefore = plan.Reminders.ToList(),
                UserId = userId,
            }, cancellationToken);

            // Thrown, not returned: the unit of work commits whatever the operation returns and
            // rolls back only on an exception, so a refused event must not leave its new habit
            // behind. The proposal is only touched once both exist.
            if (eventId == null) throw new ApplyRefused();

            proposal.CreatedHabitId = createdHabitId;
            proposal.CreatedEventId = eventId;
            await MarkAppliedAsync(proposal);
            return true;
        }

        private async Task<bool> MoveAsync(AssistantProposal proposal, string userId, CancellationToken cancellationToken)
        {
            var change = SessionChange.FromJson(proposal.PayloadJson);
            var row = await _events.GetByIdAsync(change.EventId) ?? throw new ApplyRefused();

            var moved = await _sender.Send(
                ProposalSessions.MoveCommand(row, userId, change.ToStartUtc!.Value, change.ToEndUtc!.Value, change.OccurrenceUtc),
                cancellationToken);
            if (!moved) throw new ApplyRefused();

            // A day of a series is now a day of its own, filed under its original slot.
            proposal.ChangedEventId = change.OccurrenceUtc is { } slot
                ? (await _events.GetOccurrenceChildAsync(change.EventId, slot))?.Id ?? throw new ApplyRefused()
                : change.EventId;
            await MarkAppliedAsync(proposal);
            return true;
        }

        private async Task<bool> DeleteAsync(AssistantProposal proposal, string userId, CancellationToken cancellationToken)
        {
            var change = SessionChange.FromJson(proposal.PayloadJson);
            var deleted = await _sender.Send(
                new DeleteEventCommand(change.EventId, userId, ProposalSessions.ThisOccurrence, change.OccurrenceUtc),
                cancellationToken);
            if (!deleted) throw new ApplyRefused();

            await MarkAppliedAsync(proposal);
            return true;
        }

        private Task MarkAppliedAsync(AssistantProposal proposal)
        {
            proposal.Status = AssistantProposalStatus.Applied;
            proposal.ResolvedAt = _clock.GetUtcNow().UtcDateTime;
            return _repository.UpdateProposalAsync(proposal);
        }

        /// <summary>A command refused part of the apply; unwinds the transaction.</summary>
        private sealed class ApplyRefused : Exception { }
    }

    /// <summary>The user tapped "Dismiss" on a proposal they do not want.</summary>
    public record DismissAssistantProposalCommand(string UserId, Guid ProposalId) : IRequest<ProposalActionResult>;

    public class DismissAssistantProposalCommandHandler : IRequestHandler<DismissAssistantProposalCommand, ProposalActionResult>
    {
        private readonly IAssistantRepository _repository;
        private readonly TimeProvider _clock;

        public DismissAssistantProposalCommandHandler(IAssistantRepository repository, TimeProvider clock)
        {
            _repository = repository;
            _clock = clock;
        }

        public async Task<ProposalActionResult> Handle(DismissAssistantProposalCommand request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            var proposal = await _repository.GetProposalAsync(request.ProposalId, request.UserId);
            if (proposal == null) return new(ProposalActionOutcome.NotFound);
            if (proposal.Status != AssistantProposalStatus.Pending) return new(ProposalActionOutcome.AlreadyResolved, AssistantProposalDto.From(proposal));

            proposal.Status = AssistantProposalStatus.Dismissed;
            proposal.ResolvedAt = _clock.GetUtcNow().UtcDateTime;
            await _repository.UpdateProposalAsync(proposal);
            return new(ProposalActionOutcome.Done, AssistantProposalDto.From(proposal));
        }
    }

    /// <summary>
    /// Takes back an applied proposal. For a create: deletes the event it created, and the habit
    /// if it made one. For a move: moves the session back to where it was.
    /// </summary>
    /// <remarks>
    /// <para>
    /// A create is refused once any day of that event holds the user's own state — a ticked
    /// task, a finished session, an edit — because deleting the series takes those days with
    /// it. Deleting from the calendar remains possible; undo just will not do it silently.
    /// </para>
    /// <para>
    /// A move is refused (<see cref="ProposalActionOutcome.Stale"/>) once the session has been
    /// changed again, or done. Moving a day of a series back leaves it as a day of its own at
    /// its old time, which the calendar shows exactly like the series' day.
    /// </para>
    /// <para>A delete cannot be undone here: the card offers no undo, and the request is refused.</para>
    /// </remarks>
    public record UndoAssistantProposalCommand(string UserId, Guid ProposalId) : IRequest<ProposalActionResult>;

    public class UndoAssistantProposalCommandHandler : IRequestHandler<UndoAssistantProposalCommand, ProposalActionResult>
    {
        private const string AllOccurrences = "AllOccurrences";

        private readonly IAssistantRepository _repository;
        private readonly IEventRepository _events;
        private readonly ISender _sender;
        private readonly IUnitOfWork _unitOfWork;
        private readonly TimeProvider _clock;

        public UndoAssistantProposalCommandHandler(
            IAssistantRepository repository, IEventRepository events, ISender sender, IUnitOfWork unitOfWork, TimeProvider clock)
        {
            _repository = repository;
            _events = events;
            _sender = sender;
            _unitOfWork = unitOfWork;
            _clock = clock;
        }

        public async Task<ProposalActionResult> Handle(UndoAssistantProposalCommand request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            var proposal = await _repository.GetProposalAsync(request.ProposalId, request.UserId);
            if (proposal == null) return new(ProposalActionOutcome.NotFound);
            if (proposal.Status != AssistantProposalStatus.Applied) return new(ProposalActionOutcome.AlreadyResolved, AssistantProposalDto.From(proposal));

            switch (proposal.Kind)
            {
                case AssistantProposalKind.Delete:
                    return new(ProposalActionOutcome.Refused);
                case AssistantProposalKind.Move:
                    return await MoveBackAsync(proposal, request.UserId, cancellationToken);
            }

            if (proposal.CreatedEventId is { } eventId)
            {
                var now = _clock.GetUtcNow().UtcDateTime;
                // Split-off days come back with any range: GetEventsForUserAsync returns every child row.
                var days = await _events.GetEventsForUserAsync(request.UserId, now, now);
                if (days.Any(e => e.ParentEventId == eventId)) return new(ProposalActionOutcome.HasActivity, AssistantProposalDto.From(proposal));
            }

            await _unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                // Already deleted from the calendar counts as undone: false here just means "gone".
                if (proposal.CreatedEventId is { } createdEvent)
                {
                    await _sender.Send(new DeleteEventCommand(createdEvent, request.UserId, AllOccurrences), cancellationToken);
                }
                if (proposal.CreatedHabitId is { } createdHabit)
                {
                    await _sender.Send(new DeleteHabitCommand { Id = createdHabit, UserId = request.UserId }, cancellationToken);
                }

                proposal.Status = AssistantProposalStatus.Undone;
                proposal.ResolvedAt = _clock.GetUtcNow().UtcDateTime;
                await _repository.UpdateProposalAsync(proposal);
                return true;
            }, cancellationToken);

            return new(ProposalActionOutcome.Done, AssistantProposalDto.From(proposal));
        }

        private async Task<ProposalActionResult> MoveBackAsync(AssistantProposal proposal, string userId, CancellationToken cancellationToken)
        {
            var change = SessionChange.FromJson(proposal.PayloadJson);
            var moved = proposal.ChangedEventId is { } id ? await _events.GetByIdAsync(id) : null;
            var untouched = moved != null
                && moved.UserId == userId
                && !moved.IsCompleted
                && SessionChange.SameMinute(moved.StartTime, change.ToStartUtc!.Value)
                && SessionChange.SameMinute(moved.EndTime, change.ToEndUtc!.Value);
            if (!untouched) return new(ProposalActionOutcome.Stale, AssistantProposalDto.From(proposal));

            var refused = false;
            await _unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                // No occurrence date: the moved session is a row of its own now — the one-off
                // event, or the day split off from its series.
                if (!await _sender.Send(
                        ProposalSessions.MoveCommand(moved!, userId, change.FromStartUtc, change.FromEndUtc, occurrenceUtc: null),
                        cancellationToken))
                {
                    refused = true;
                    return false;
                }

                proposal.Status = AssistantProposalStatus.Undone;
                proposal.ResolvedAt = _clock.GetUtcNow().UtcDateTime;
                await _repository.UpdateProposalAsync(proposal);
                return true;
            }, cancellationToken);

            return refused
                ? new(ProposalActionOutcome.Refused)
                : new(ProposalActionOutcome.Done, AssistantProposalDto.From(proposal));
        }
    }
}
