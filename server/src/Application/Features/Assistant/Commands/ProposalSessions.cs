using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Assistant.Scheduling;
using HabitTracker.Application.Features.Events.Commands;
using HabitTracker.Domain.Entities;
using MediatR;

namespace HabitTracker.Application.Features.Assistant.Commands
{
    /// <summary>How a move or delete proposal finds its session and changes it.</summary>
    public static class ProposalSessions
    {
        /// <summary>
        /// The only scope a proposal uses. On a series it means one day; on anything else it
        /// falls through to the plain edit or delete of that event — never the whole series.
        /// </summary>
        public const string ThisOccurrence = "ThisOccurrence";

        /// <summary>The session <paramref name="change"/> was proposed for, as the calendar lists it now; null when gone.</summary>
        public static async Task<EventOccurrence?> FindAsync(
            ISender sender, string userId, SessionChange change, CancellationToken cancellationToken)
        {
            var occurrences = await SessionChange.OccurrencesAsync(
                sender, userId, change.FromStartUtc.AddDays(-1), change.FromEndUtc.AddDays(1),
                StreakCalculator.DefaultDayBoundaryOffset, cancellationToken);
            return SessionChange.Locate(occurrences, change.EventId, change.FromStartUtc);
        }

        /// <summary>
        /// Moves one session of <paramref name="row"/> to a new time, keeping everything else
        /// about it: title, habit, category, target duration, reminders.
        /// </summary>
        /// <param name="occurrenceUtc">For a day of a series, which day; null for any other event.</param>
        public static UpdateEventCommand MoveCommand(
            Event row, string userId, DateTime startUtc, DateTime endUtc, DateTime? occurrenceUtc) => new()
            {
                EventId = row.Id,
                UserId = userId,
                Title = row.Title,
                StartTime = startUtc,
                EndTime = endUtc,
                HabitId = row.HabitId,
                CategoryId = row.CategoryId,
                TargetDuration = row.TargetDuration > TimeSpan.Zero ? row.TargetDuration : null,
                EditScope = ThisOccurrence,
                OriginalOccurrenceDate = occurrenceUtc,
                // Null keeps what is stored (or, for a day of a series, the series' reminders).
                ReminderMinutesBefore = null,
            };
    }
}
