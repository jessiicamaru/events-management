using HabitTracker.Domain.Entities;

namespace HabitTracker.Application.Features.Squads
{
    /// <summary>What a squad's own fields may hold.</summary>
    public static class SquadRules
    {
        /// <summary>The squad name to save, trimmed; throws when it is empty or too long.</summary>
        public static string Name(string? name)
        {
            var trimmed = name?.Trim() ?? string.Empty;
            if (trimmed.Length == 0 || trimmed.Length > Squad.MaxNameLength)
            {
                // An empty name broke the app, which draws a squad by its first letter.
                throw new Exception($"A squad needs a name of at most {Squad.MaxNameLength} characters.");
            }
            return trimmed;
        }

        /// <summary>The nickname to save, trimmed, or null to remove it; throws when it is too long.</summary>
        public static string? Nickname(string? nickname)
        {
            var trimmed = nickname?.Trim();
            if (string.IsNullOrEmpty(trimmed)) return null;
            if (trimmed.Length > SquadMember.MaxNicknameLength)
            {
                throw new Exception($"A nickname can be at most {SquadMember.MaxNicknameLength} characters.");
            }
            return trimmed;
        }
    }
}
