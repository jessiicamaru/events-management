using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;

namespace HabitTracker.Application.Tests.TestDoubles
{
    /// <summary>
    /// Squads, their members and their XP ledger in memory, deleting a squad's rows with it as the
    /// database's cascades do. Members carry their <see cref="SquadMember.User"/>, as the real
    /// repository's includes load it.
    /// </summary>
    public class InMemorySquadRepository : ISquadRepository
    {
        public readonly List<Squad> Squads = new();
        public readonly List<SquadMember> Members = new();
        public readonly List<SquadXpGrant> Grants = new();
        public readonly List<SquadChatMessage> Chat = new();
        public readonly Dictionary<string, ApplicationUser> Users = new();

        public Squad AddSquad(string name = "Chạy sáng")
        {
            var squad = new Squad { Name = name };
            Squads.Add(squad);
            return squad;
        }

        public SquadMember AddMember(Squad squad, string userId, string role = SquadMember.MemberRole,
            bool approved = true, DateTime? joinedAt = null, bool contributes = true)
        {
            if (!Users.TryGetValue(userId, out var user))
            {
                user = new ApplicationUser { Id = userId, Email = $"{userId}@x.io" };
                Users[userId] = user;
            }
            var member = new SquadMember
            {
                SquadId = squad.Id, Squad = squad, UserId = userId, User = user, Role = role,
                IsApproved = approved, XpContributionEnabled = contributes,
                JoinedAt = joinedAt ?? new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc),
            };
            Members.Add(member);
            return member;
        }

        public Task<List<Squad>> GetSquadsByUserIdAsync(string userId) =>
            Task.FromResult(Members.Where(m => m.UserId == userId && m.IsApproved).Select(m => m.Squad!).ToList());

        public Task<Squad?> GetSquadByIdAsync(Guid squadId) => Task.FromResult(Squads.FirstOrDefault(s => s.Id == squadId));

        public Task<List<SquadMember>> GetSquadMembersAsync(Guid squadId) =>
            Task.FromResult(Members.Where(m => m.SquadId == squadId).ToList());

        public Task<SquadMember?> GetMembershipAsync(Guid squadId, string userId) =>
            Task.FromResult(Members.FirstOrDefault(m => m.SquadId == squadId && m.UserId == userId));

        public Task<List<SquadMember>> GetPendingMembersAsync(Guid squadId) =>
            Task.FromResult(Members.Where(m => m.SquadId == squadId && !m.IsApproved).ToList());

        public Task<List<SquadMember>> GetPendingRequestsOfUserAsync(string userId) =>
            Task.FromResult(Members.Where(m => m.UserId == userId && !m.IsApproved).OrderBy(m => m.JoinedAt).ToList());

        public Task<Squad> CreateSquadAsync(Squad squad, string adminUserId)
        {
            Squads.Add(squad);
            AddMember(squad, adminUserId, SquadMember.LeaderRole);
            return Task.FromResult(squad);
        }

        public Task AddMemberAsync(Guid squadId, string userId, string role, bool isApproved)
        {
            AddMember(Squads.Single(s => s.Id == squadId), userId, role, isApproved, DateTime.UtcNow);
            return Task.CompletedTask;
        }

        public Task<int> GetMemberCountAsync(Guid squadId) =>
            Task.FromResult(Members.Count(m => m.SquadId == squadId && m.IsApproved));

        public Task UpdateAsync(Squad squad) => Task.CompletedTask;

        public Task UpdateMemberAsync(SquadMember member) => Task.CompletedTask;

        public Task RemoveMemberAsync(Guid squadId, string userId)
        {
            Members.RemoveAll(m => m.SquadId == squadId && m.UserId == userId);
            return Task.CompletedTask;
        }

        public Task DeleteSquadAsync(Guid squadId)
        {
            Squads.RemoveAll(s => s.Id == squadId);
            Members.RemoveAll(m => m.SquadId == squadId);
            Grants.RemoveAll(g => g.SquadId == squadId);
            Chat.RemoveAll(c => c.SquadId == squadId);
            return Task.CompletedTask;
        }

        public Task<List<SquadChatMessage>> GetChatMessageHistoryAsync(Guid squadId, int limit = 50) =>
            Task.FromResult(Chat.Where(c => c.SquadId == squadId).OrderBy(c => c.SentAt).TakeLast(limit).ToList());

        public Task SaveChatMessageAsync(SquadChatMessage message)
        {
            Chat.Add(message);
            return Task.CompletedTask;
        }

        public Task AddXpGrantAsync(SquadXpGrant grant)
        {
            var existing = Grants.FirstOrDefault(g => g.SquadId == grant.SquadId && g.UserId == grant.UserId && g.Source == grant.Source);
            if (existing != null) existing.Xp += grant.Xp;
            else Grants.Add(grant);
            return Task.CompletedTask;
        }

        public Task<List<SquadXpGrant>> GetXpGrantsAsync(string userId, string source) =>
            Task.FromResult(Grants.Where(g => g.UserId == userId && g.Source == source).ToList());

        public Task RemoveXpGrantsAsync(IEnumerable<SquadXpGrant> grants)
        {
            foreach (var grant in grants.ToList()) Grants.Remove(grant);
            return Task.CompletedTask;
        }
    }
}
