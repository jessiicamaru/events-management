using System;

namespace HabitTracker.Domain.Entities
{
    /// <summary>
    /// XP one member brought one squad from one source — completing an event, or checking in to a
    /// squad's session. A squad's total counts only XP earned while its members belonged to it, so
    /// the total is stored (<see cref="Squad.TotalSquadXP"/>), and this row is what lets an undo take
    /// back exactly what that source gave, from exactly the squads it gave it to — not from whichever
    /// squads the member happens to be in when they undo. It outlives the membership: a member who
    /// leaves leaves their share behind.
    /// </summary>
    public class SquadXpGrant
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public Guid SquadId { get; set; }
        public Squad? Squad { get; set; }
        public string UserId { get; set; } = string.Empty;

        /// <summary>What earned it, as <c>XpSource</c> names it, such as <c>event:{id}</c>.</summary>
        public string Source { get; set; } = string.Empty;

        public int Xp { get; set; }
        public DateTime GrantedAt { get; set; } = DateTime.UtcNow;

        public const int MaxSourceLength = 100;
    }
}
