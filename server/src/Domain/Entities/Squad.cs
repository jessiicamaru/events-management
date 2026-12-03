using System;

namespace HabitTracker.Domain.Entities
{
    public class Squad
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public string Name { get; set; } = string.Empty;

        /// <summary>The longest a squad's name may be.</summary>
        public const int MaxNameLength = 50;
        public int MaxMembers { get; set; } = 5;
        public bool RequireApproval { get; set; } = false;
        /// <summary>
        /// XP its members earned while they belonged to it, kept as it is earned (see
        /// <see cref="SquadXpGrant"/>) — not the sum of its members' lifetime XP, which counted what
        /// a newcomer earned before joining and dropped what a leaver had earned in it.
        /// </summary>
        public int TotalSquadXP { get; set; } = 0;
        public string UnlockedHeatmapColor { get; set; } = "#22c55e"; // default green
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
