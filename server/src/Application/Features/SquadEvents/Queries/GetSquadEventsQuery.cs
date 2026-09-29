using HabitTracker.Application.Common;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.SquadEvents.Queries
{
    /// <summary>A member, as a squad's calendar names them.</summary>
    public sealed record SquadEventMemberDto(string UserId, string Name);

    /// <summary>One of an event's tasks at one session.</summary>
    /// <param name="Done">The caller has ticked it for this session.</param>
    /// <param name="DoneBy">Current members who have ticked it for this session.</param>
    public sealed record SquadEventTaskDto(
        Guid Id,
        string Title,
        string? Description,
        Priority Priority,
        int? EstimatedMinutes,
        bool Done,
        IReadOnlyList<SquadEventMemberDto> DoneBy);

    /// <summary>One session on a squad's calendar, as the app draws it.</summary>
    /// <param name="Start">UTC.</param>
    /// <param name="OccurrenceDate">The local day that names this session: "yyyy-MM-dd". A check-in is filed under it.</param>
    /// <param name="CanManage">The caller leads the squad, so may edit or delete it.</param>
    /// <param name="CheckedIn">The caller has done this session.</param>
    /// <param name="DoneBy">Current members who have done it; someone who has left is not listed.</param>
    /// <param name="MemberCount">Approved members now, what <paramref name="DoneBy"/> is out of.</param>
    /// <param name="CheckInOpen">
    /// The caller may check in to it now: its day has come, it was not before they joined, and it is
    /// not more than <see cref="SquadEventRules.CheckInDays"/> days ago.
    /// </param>
    public sealed record SquadEventSessionDto(
        Guid EventId,
        Guid SquadId,
        string SquadName,
        string Title,
        DateTime Start,
        DateTime End,
        string OccurrenceDate,
        string? RecurrenceRule,
        Guid? CategoryId,
        string CreatedByUserId,
        string? CreatedByName,
        bool CanManage,
        bool CheckedIn,
        IReadOnlyList<SquadEventMemberDto> DoneBy,
        int MemberCount,
        IReadOnlyList<int> ReminderMinutesBefore,
        IReadOnlyList<SquadEventTaskDto> Tasks,
        bool CheckInOpen);

    /// <summary>
    /// Every session in [<see cref="From"/>, <see cref="To"/>) on the calendars of the squads the
    /// caller is an approved member of — or of one of them — series expanded.
    /// </summary>
    /// <remarks>
    /// A squad's calendar is the squad's: membership, not authorship or join date, is what
    /// lets someone see it. A pending request sees nothing; asking for a squad one is not in
    /// returns nothing rather than an error, so it cannot be used to probe squad ids.
    /// </remarks>
    public record GetSquadEventsQuery(string UserId, DateTime From, DateTime To, Guid? SquadId = null)
        : IRequest<IReadOnlyList<SquadEventSessionDto>>;

    public class GetSquadEventsQueryHandler : IRequestHandler<GetSquadEventsQuery, IReadOnlyList<SquadEventSessionDto>>
    {
        private readonly ISquadEventRepository _events;
        private readonly ISquadRepository _squads;
        private readonly TimeProvider _clock;

        public GetSquadEventsQueryHandler(ISquadEventRepository events, ISquadRepository squads, TimeProvider clock)
        {
            _events = events;
            _squads = squads;
            _clock = clock;
        }

        public async Task<IReadOnlyList<SquadEventSessionDto>> Handle(GetSquadEventsQuery request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            var from = RecurrenceExceptions.ToUtc(request.From);
            var to = RecurrenceExceptions.ToUtc(request.To);
            if (to <= from || to - from > TimeSpan.FromDays(SquadEventRules.MaxRangeDays))
            {
                throw new ArgumentException($"The range must be positive and at most {SquadEventRules.MaxRangeDays} days.", nameof(request));
            }

            // Approved memberships only (GetSquadsByUserIdAsync filters them).
            var squads = (await _squads.GetSquadsByUserIdAsync(request.UserId))
                .Where(s => request.SquadId == null || s.Id == request.SquadId)
                .ToList();
            if (squads.Count == 0) return Array.Empty<SquadEventSessionDto>();

            var members = new Dictionary<Guid, List<SquadMember>>();
            foreach (var squad in squads)
            {
                members[squad.Id] = (await _squads.GetSquadMembersAsync(squad.Id)).Where(m => m.IsApproved).ToList();
            }

            var events = await _events.GetForSquadsAsync(squads.Select(s => s.Id).ToList(), from, to);
            var sessions = SquadEventRules.Sessions(events, from, to);
            if (sessions.Count == 0) return Array.Empty<SquadEventSessionDto>();

            var checkIns = (await _events.GetCheckInsAsync(
                    events.Select(e => e.Id).ToList(), sessions.Min(s => s.Date), sessions.Max(s => s.Date)))
                .ToLookup(c => (c.SquadEventId, c.OccurrenceDate));
            var names = squads.ToDictionary(s => s.Id, s => s.Name);
            var tasks = (await _events.GetTasksAsync(events.Select(e => e.Id).ToList())).ToLookup(t => t.SquadEventId);
            var ticks = (await _events.GetTaskChecksAsync(
                    tasks.SelectMany(g => g).Select(t => t.Id).ToList(), sessions.Min(s => s.Date), sessions.Max(s => s.Date)))
                .ToLookup(c => (c.SquadEventTaskId, c.OccurrenceDate));
            var now = _clock.GetUtcNow().UtcDateTime;

            return sessions.Select(session =>
            {
                var e = session.Event;
                var squadMembers = members[e.SquadId];
                var caller = squadMembers.FirstOrDefault(m => m.UserId == request.UserId);
                var doneIds = checkIns[(e.Id, session.Date)].Select(c => c.UserId).ToHashSet();

                return new SquadEventSessionDto(
                    e.Id,
                    e.SquadId,
                    names[e.SquadId],
                    e.Title,
                    session.Start,
                    session.End,
                    session.Date.ToString("yyyy-MM-dd"),
                    e.RecurrenceRule,
                    e.CategoryId,
                    e.CreatedByUserId,
                    squadMembers.FirstOrDefault(m => m.UserId == e.CreatedByUserId) is { } creator ? NameOf(creator) : null,
                    SquadAccess.CanManage(caller),
                    doneIds.Contains(request.UserId),
                    squadMembers.Where(m => doneIds.Contains(m.UserId)).Select(m => new SquadEventMemberDto(m.UserId, NameOf(m))).ToList(),
                    squadMembers.Count,
                    e.ReminderMinutesBefore,
                    tasks[e.Id].Select(task =>
                    {
                        var tickedBy = ticks[(task.Id, session.Date)].Select(c => c.UserId).ToHashSet();
                        return new SquadEventTaskDto(
                            task.Id,
                            task.Title,
                            task.Description,
                            task.Priority,
                            task.EstimatedMinutes,
                            tickedBy.Contains(request.UserId),
                            squadMembers.Where(m => tickedBy.Contains(m.UserId)).Select(m => new SquadEventMemberDto(m.UserId, NameOf(m))).ToList());
                    }).ToList(),
                    caller != null && SquadEventRules.CheckInWindow(session.Date, caller.JoinedAt, now) == CheckInWindow.Open);
            }).ToList();
        }

        /// <summary>The nickname a member chose, else the part of their email before the @.</summary>
        private static string NameOf(SquadMember member) =>
            !string.IsNullOrWhiteSpace(member.Nickname)
                ? member.Nickname!
                : member.User?.Email?.Split('@')[0] ?? member.UserId;
    }
}
