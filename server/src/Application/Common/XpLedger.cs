using System;
using System.Threading.Tasks;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;

namespace HabitTracker.Application.Common
{
    /// <summary>
    /// Adds XP to a user, and the same amount to every squad they contribute to — the one path
    /// XP takes, whether it came from completing an event, finishing a session or checking in
    /// to a squad's session. A negative amount is a refund; nothing goes below zero.
    /// </summary>
    public static class XpLedger
    {
        public static async Task ApplyAsync(
            IUserRepository users, ISquadRepository squads, string userId, int xpDelta)
        {
            var user = await users.GetByIdAsync(userId);
            if (user == null) return;

            await ApplyAsync(users, squads, user, xpDelta);
        }

        public static async Task ApplyAsync(
            IUserRepository users, ISquadRepository squads, ApplicationUser user, int xpDelta)
        {
            user.TotalXP = Math.Max(0, user.TotalXP + xpDelta);
            await users.UpdateAsync(user);

            foreach (var squad in await squads.GetSquadsByUserIdAsync(user.Id))
            {
                var membership = await squads.GetMembershipAsync(squad.Id, user.Id);
                if (membership != null && membership.XpContributionEnabled && membership.IsApproved)
                {
                    squad.TotalSquadXP = Math.Max(0, squad.TotalSquadXP + xpDelta);
                    await squads.UpdateAsync(squad);
                }
            }
        }
    }
}
