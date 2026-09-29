using System.Text.RegularExpressions;
using HabitTracker.Application.Common;
using HabitTracker.Domain.Entities;

namespace HabitTracker.Application.Features.SquadEvents
{
    /// <summary>One session of a squad event: the event, when it runs, and the local day that names it.</summary>
    public sealed record SquadEventSession(SquadEvent Event, DateTime Start, DateTime End, DateOnly Date);

    /// <summary>Whether a member may check in to a session now, and if not, why.</summary>
    public enum CheckInWindow
    {
        Open,
        NotYet,

        /// <summary>The session was before the member joined the squad.</summary>
        BeforeJoining,

        /// <summary>More than <see cref="SquadEventRules.CheckInDays"/> days ago.</summary>
        Closed,
    }

    /// <summary>What a squad event may hold, and how it turns into sessions.</summary>
    public static class SquadEventRules
    {
        public const int MaxTitleLength = 100;

        /// <summary>A session is at most a day long, so a day holds at most one session of an event.</summary>
        public static readonly TimeSpan MaxLength = TimeSpan.FromDays(1);

        /// <summary>The widest range the calendar asks for at once.</summary>
        public const int MaxRangeDays = 62;

        private static readonly TimeSpan Offset = StreakCalculator.DefaultDayBoundaryOffset;

        // The two shapes the app writes: every day, or chosen weekdays. Both give at most one
        // session a day, which is what lets a check-in be filed by day.
        private static readonly Regex AllowedRule = new(
            @"^RRULE:FREQ=(DAILY|WEEKLY;BYDAY=(MO|TU|WE|TH|FR|SA|SU)(,(MO|TU|WE|TH|FR|SA|SU))*)$",
            RegexOptions.CultureInvariant);

        /// <summary>Why the fields cannot be saved, or null when they can.</summary>
        public static string? Problem(string? title, DateTime startUtc, DateTime endUtc, string? recurrenceRule)
        {
            var trimmed = title?.Trim() ?? string.Empty;
            if (trimmed.Length == 0 || trimmed.Length > MaxTitleLength)
            {
                return $"The title is required, at most {MaxTitleLength} characters.";
            }
            if (endUtc <= startUtc) return "The end must be after the start.";
            if (endUtc - startUtc > MaxLength) return "A session can last at most a day.";
            if (recurrenceRule != null && !AllowedRule.IsMatch(recurrenceRule))
            {
                return "Repeat every day (RRULE:FREQ=DAILY) or on weekdays (RRULE:FREQ=WEEKLY;BYDAY=MO,WE).";
            }
            return null;
        }

        /// <summary>
        /// How many days after a session a member may still check in to it — the session's own day
        /// and the six after it. A check-in grants XP, and with no bound anyone, a newcomer
        /// included, could claim every past day of a long-running series.
        /// </summary>
        public const int CheckInDays = 7;

        /// <summary>Whether a member who joined at <paramref name="joinedAtUtc"/> may check in to the session on <paramref name="date"/> now.</summary>
        public static CheckInWindow CheckInWindow(DateOnly date, DateTime joinedAtUtc, DateTime nowUtc)
        {
            var today = LocalDate(nowUtc);
            if (date > today) return SquadEvents.CheckInWindow.NotYet;
            if (date < LocalDate(joinedAtUtc)) return SquadEvents.CheckInWindow.BeforeJoining;
            if (date <= today.AddDays(-CheckInDays)) return SquadEvents.CheckInWindow.Closed;
            return SquadEvents.CheckInWindow.Open;
        }

        /// <summary>The local day a UTC instant falls on.</summary>
        public static DateOnly LocalDate(DateTime utc) =>
            DateOnly.FromDateTime(RecurrenceExceptions.ToUtc(utc) + Offset);

        /// <summary>Local midnight of <paramref name="date"/>, in UTC.</summary>
        public static DateTime StartOfDay(DateOnly date) =>
            DateTime.SpecifyKind(date.ToDateTime(TimeOnly.MinValue) - Offset, DateTimeKind.Utc);

        /// <summary>Every session of <paramref name="events"/> that starts in [<paramref name="fromUtc"/>, <paramref name="toUtc"/>), by start.</summary>
        public static IReadOnlyList<SquadEventSession> Sessions(
            IEnumerable<SquadEvent> events, DateTime fromUtc, DateTime toUtc)
        {
            var byId = events.ToDictionary(e => e.Id);
            // RecurrenceExpander speaks Event; a squad event has the fields it reads.
            var asEvents = byId.Values.Select(AsSeries).ToList();

            return RecurrenceExpander.Expand(asEvents, fromUtc, toUtc, Offset)
                .Where(o => o.Start >= RecurrenceExceptions.ToUtc(fromUtc))
                .Select(o => new SquadEventSession(byId[o.Event.Id], o.Start, o.End, LocalDate(o.Start)))
                .ToList();
        }

        /// <summary>The session of <paramref name="squadEvent"/> on <paramref name="date"/>, or null when it has none that day.</summary>
        public static SquadEventSession? SessionOn(SquadEvent squadEvent, DateOnly date) =>
            Sessions(new[] { squadEvent }, StartOfDay(date), StartOfDay(date.AddDays(1))).FirstOrDefault();

        /// <summary>Takes <paramref name="date"/>'s session off a series.</summary>
        public static void SkipDay(SquadEvent series, SquadEventSession session)
        {
            var asEvent = AsSeries(series);
            RecurrenceExceptions.Add(asEvent, session.Start);
            series.RecurrenceExceptionDates = asEvent.RecurrenceExceptionDates;
        }

        private static Event AsSeries(SquadEvent e) => new()
        {
            Id = e.Id,
            Title = e.Title,
            StartTime = e.StartTime,
            EndTime = e.EndTime,
            RecurrenceRule = e.RecurrenceRule,
            RecurrenceExceptionDates = e.RecurrenceExceptionDates,
        };
    }
}
