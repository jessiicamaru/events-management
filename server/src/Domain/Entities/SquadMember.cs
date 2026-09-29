using System;

namespace HabitTracker.Domain.Entities
{
    public class SquadMember
    {
        public Guid SquadId { get; set; }
        public Squad? Squad { get; set; }

        public string UserId { get; set; } = string.Empty;
        public ApplicationUser? User { get; set; }

        /// <summary>The member who can change the squad and its shared data.</summary>
        public const string LeaderRole = "Leader";

        /// <summary>Everyone else.</summary>
        public const string MemberRole = "Member";

        public string Role { get; set; } = MemberRole;
        public string? Nickname { get; set; }

        /// <summary>The longest a nickname may be.</summary>
        public const int MaxNicknameLength = 30;

        public bool IsMuted { get; set; } = false;
        public bool XpContributionEnabled { get; set; } = true;
        public bool IsApproved { get; set; } = true;

        /// <summary>When they became a member: when they joined, or when a leader approved them.</summary>
        public DateTime JoinedAt { get; set; } = DateTime.UtcNow;
    }
}
