using System;

namespace HabitTracker.Application.Common
{
    /// <summary>
    /// Names what earned some XP, so that undoing it takes back what it gave the member's squads
    /// (<see cref="Domain.Entities.SquadXpGrant"/>).
    /// </summary>
    public static class XpSource
    {
        /// <summary>Completing a personal event, by toggling it or finishing its focus session.</summary>
        public static string Event(Guid eventId) => $"event:{eventId}";

        /// <summary>Checking in to one day of a squad's event.</summary>
        public static string SquadCheckIn(Guid checkInId) => $"squad-check-in:{checkInId}";
    }
}
