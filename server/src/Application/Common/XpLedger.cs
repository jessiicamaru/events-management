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
    /// <remarks>
    /// A squad's share is recorded against <c>source</c> (<see cref="XpSource"/>), and a refund
    /// takes back exactly those shares: from the squads the grant went to, including one the member
    /// has since left, and not from a squad they joined afterwards. Refunding by the squads the
    /// member was in at the time of the undo took XP from squads that never had it.
    /// </remarks>
    public static class XpLedger
    {
        public static async Task ApplyAsync(
            IUserRepository users, ISquadRepository squads, string userId, int xpDelta, string source)
        {
            var user = await users.GetByIdAsync(userId);
            if (user == null) return;

            await ApplyAsync(users, squads, user, xpDelta, source);
        }

        public static async Task ApplyAsync(
            IUserRepository users, ISquadRepository squads, ApplicationUser user, int xpDelta, string source)
        {
            user.TotalXP = Math.Max(0, user.TotalXP + xpDelta);
            await users.UpdateAsync(user);

            if (xpDelta > 0) await GrantAsync(squads, user.Id, xpDelta, source);
            else if (xpDelta < 0) await RefundAsync(squads, user.Id, source);
        }

        private static async Task GrantAsync(ISquadRepository squads, string userId, int xp, string source)
        {
            foreach (var squad in await squads.GetSquadsByUserIdAsync(userId))
            {
                var membership = await squads.GetMembershipAsync(squad.Id, userId);
                if (!SquadAccess.CanRead(membership) || !membership!.XpContributionEnabled) continue;

                squad.TotalSquadXP += xp;
                await squads.UpdateAsync(squad);
                await squads.AddXpGrantAsync(new SquadXpGrant { SquadId = squad.Id, UserId = userId, Source = source, Xp = xp });
            }
        }

        private static async Task RefundAsync(ISquadRepository squads, string userId, string source)
        {
            var grants = await squads.GetXpGrantsAsync(userId, source);
            foreach (var grant in grants)
            {
                // Gone with a deleted squad, whose grants went with it — nothing to take back from.
                var squad = await squads.GetSquadByIdAsync(grant.SquadId);
                if (squad == null) continue;

                squad.TotalSquadXP = Math.Max(0, squad.TotalSquadXP - grant.Xp);
                await squads.UpdateAsync(squad);
            }
            if (grants.Count > 0) await squads.RemoveXpGrantsAsync(grants);
        }
    }
}
