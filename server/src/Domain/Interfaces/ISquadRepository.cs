using HabitTracker.Domain.Entities;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace HabitTracker.Domain.Interfaces
{
    public interface ISquadRepository
    {
        Task<List<Squad>> GetSquadsByUserIdAsync(string userId);
        Task<Squad?> GetSquadByIdAsync(Guid squadId);
        Task<List<SquadMember>> GetSquadMembersAsync(Guid squadId);
        Task<SquadMember?> GetMembershipAsync(Guid squadId, string userId);
        Task<List<SquadMember>> GetPendingMembersAsync(Guid squadId);

        /// <summary><paramref name="userId"/>'s requests to join that no leader has answered yet, with their squads.</summary>
        Task<List<SquadMember>> GetPendingRequestsOfUserAsync(string userId);
        Task<Squad> CreateSquadAsync(Squad squad, string adminUserId);
        Task AddMemberAsync(Guid squadId, string userId, string role, bool isApproved);
        Task<int> GetMemberCountAsync(Guid squadId);
        Task UpdateAsync(Squad squad);
        Task UpdateMemberAsync(SquadMember member);
        Task RemoveMemberAsync(Guid squadId, string userId);
        Task DeleteSquadAsync(Guid squadId);
        Task<List<SquadChatMessage>> GetChatMessageHistoryAsync(Guid squadId, int limit = 50);
        Task SaveChatMessageAsync(SquadChatMessage message);

        /// <summary>
        /// Records XP a member brought a squad from one source, adding to what that source already
        /// gave that squad, if anything.
        /// </summary>
        Task AddXpGrantAsync(SquadXpGrant grant);

        /// <summary>What <paramref name="source"/> gave any squad through <paramref name="userId"/>.</summary>
        Task<List<SquadXpGrant>> GetXpGrantsAsync(string userId, string source);

        Task RemoveXpGrantsAsync(IEnumerable<SquadXpGrant> grants);
    }
}
