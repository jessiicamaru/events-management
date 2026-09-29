using System;
using System.Collections.Generic;

namespace HabitTracker.Domain.Entities
{
    /// <summary>
    /// An event on a squad's own calendar. It belongs to the squad, not to whoever created it:
    /// every approved member sees it, members who join later see it too, and it stays when its
    /// creator leaves.
    /// </summary>
    /// <remarks>
    /// Kept apart from <see cref="Event"/> on purpose. A personal event has one completion,
    /// syncs to its owner's Google Calendar, and splits a day off its series to hold per-day
    /// state; a squad event is done by each member separately (<see cref="SquadEventCheckIn"/>)
    /// and syncs nowhere. A series is edited as a whole; one day can only be taken off it.
    /// </remarks>
    public class SquadEvent
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid SquadId { get; set; }
        public Squad? Squad { get; set; }

        /// <summary>Who made it, shown on it. Only the squad's leader may change or delete it.</summary>
        public string CreatedByUserId { get; set; } = string.Empty;

        public string Title { get; set; } = string.Empty;
        public DateTime StartTime { get; set; }
        public DateTime EndTime { get; set; }

        /// <summary>
        /// "RRULE:FREQ=DAILY" or "RRULE:FREQ=WEEKLY;BYDAY=…", or null for a single session. At
        /// most one session a day, so a day identifies a session.
        /// </summary>
        public string? RecurrenceRule { get; set; }

        /// <summary>Days taken off the series, in <c>RecurrenceExceptions</c>' format.</summary>
        public string? RecurrenceExceptionDates { get; set; }

        /// <summary>One of the squad's own categories, or none.</summary>
        public Guid? CategoryId { get; set; }

        public List<int> ReminderMinutesBefore { get; set; } = new();
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    }

    /// <summary>One member marking one session of a squad event as done.</summary>
    /// <remarks>
    /// Filed by the session's <b>local date</b>, not its start time, so moving the whole series
    /// to another hour keeps who has done which day. That is why a squad event has at most one
    /// session a day.
    /// </remarks>
    public class SquadEventCheckIn
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid SquadEventId { get; set; }
        public SquadEvent? SquadEvent { get; set; }
        public string UserId { get; set; } = string.Empty;
        public DateOnly OccurrenceDate { get; set; }
        public DateTime CompletedAt { get; set; } = DateTime.UtcNow;

        /// <summary>What checking in granted, so taking it back refunds exactly that.</summary>
        public int AwardedXp { get; set; }
    }
}
