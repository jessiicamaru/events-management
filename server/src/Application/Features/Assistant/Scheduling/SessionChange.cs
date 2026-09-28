using System.Text.Json;
using System.Text.Json.Serialization;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Assistant.Harness;
using HabitTracker.Application.Features.Events.Queries;
using HabitTracker.Domain.Entities;
using MediatR;

namespace HabitTracker.Application.Features.Assistant.Scheduling
{
    /// <summary>
    /// What a <c>propose_change</c> proposal does when applied: move one session to another
    /// time, or delete it. Stored as <see cref="AssistantProposal.PayloadJson"/>; the proposal's
    /// <see cref="AssistantProposal.Kind"/> says which.
    /// </summary>
    /// <remarks>
    /// Only ever one session — a one-off event, a day already split off from its series, or one
    /// day of a series — never a whole series. It also records the session as it was when
    /// proposed, so applying can tell that it has changed since and refuse instead of acting on
    /// something the card no longer describes.
    /// </remarks>
    /// <param name="EventId">
    /// The row to act on: the event itself, or, for a day of a series, the <b>series</b> — the
    /// id <c>get_events</c> gives for that day.
    /// </param>
    /// <param name="OccurrenceUtc">For a day of a series, which day; null for any other event.</param>
    /// <param name="ToStartUtc">For a move, the new start; the length stays the same.</param>
    /// <param name="Conflicts">For a move, what the new time clashes with.</param>
    public sealed record SessionChange(
        Guid EventId,
        DateTime? OccurrenceUtc,
        string Title,
        string? HabitName,
        DateTime FromStartUtc,
        DateTime FromEndUtc,
        DateTime? ToStartUtc,
        IReadOnlyList<ScheduleConflict> Conflicts)
    {
        [JsonIgnore]
        public TimeSpan Length => FromEndUtc - FromStartUtc;

        [JsonIgnore]
        public DateTime? ToEndUtc => ToStartUtc + Length;

        [JsonIgnore]
        public bool IsSeriesDay => OccurrenceUtc != null;

        public string ToJson() => JsonSerializer.Serialize(this, ToolJson.Options);

        public static SessionChange FromJson(string json) =>
            JsonSerializer.Deserialize<SessionChange>(json, ToolJson.Options)
            ?? throw new InvalidOperationException("Empty proposal payload.");

        /// <summary>
        /// Every session in [<paramref name="fromUtc"/>, <paramref name="toUtc"/>), series
        /// expanded, as <c>get_events</c> lists them — through the same query.
        /// </summary>
        public static async Task<IReadOnlyList<EventOccurrence>> OccurrencesAsync(
            ISender sender, string userId, DateTime fromUtc, DateTime toUtc, TimeSpan offset, CancellationToken cancellationToken)
        {
            var events = await sender.Send(
                new GetEventsQuery { UserId = userId, StartTime = fromUtc, EndTime = toUtc }, cancellationToken);
            return RecurrenceExpander.Expand(events, fromUtc, toUtc, offset);
        }

        /// <summary>
        /// The session <c>get_events</c> listed with <paramref name="eventId"/> starting at
        /// <paramref name="startUtc"/> (to the minute), or null. A day of a series carries the
        /// series' id, so the start is what tells its days apart.
        /// </summary>
        public static EventOccurrence? Locate(IEnumerable<EventOccurrence> occurrences, Guid eventId, DateTime startUtc) =>
            occurrences.FirstOrDefault(o => o.Event.Id == eventId && SameMinute(o.Start, startUtc));

        /// <summary>
        /// Whether <paramref name="occurrence"/> is still the session this change was proposed
        /// for: same kind of row, same times, and still not done.
        /// </summary>
        public bool StillDescribes(EventOccurrence? occurrence) =>
            occurrence != null
            && occurrence.IsSeriesDay == IsSeriesDay
            && SameMinute(occurrence.Start, FromStartUtc)
            && SameMinute(occurrence.End, FromEndUtc)
            && !IsDone(occurrence);

        /// <summary>A day of a series starts undone: completion lives on a split-off day's own row.</summary>
        public static bool IsDone(EventOccurrence occurrence) => !occurrence.IsSeriesDay && occurrence.Event.IsCompleted;

        /// <summary>The same instant to the minute, whatever <see cref="DateTime.Kind"/> each was read with.</summary>
        public static bool SameMinute(DateTime a, DateTime b) =>
            Math.Abs((RecurrenceExceptions.ToUtc(a) - RecurrenceExceptions.ToUtc(b)).TotalMinutes) < 1;
    }
}
