using System;
using System.Linq;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Domain.Entities;
using HabitTracker.Infrastructure.Data;
using HabitTracker.Infrastructure.Repositories;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace HabitTracker.Application.Tests.Infrastructure
{
    /// <summary>
    /// The squad XP ledger's rows — one per squad, member and source, found again for an undo — and
    /// the pending requests a user has.
    /// </summary>
    public class SquadRepositoryTests
    {
        private readonly ApplicationDbContext _context = new(
            new DbContextOptionsBuilder<ApplicationDbContext>()
                .UseInMemoryDatabase(Guid.NewGuid().ToString())
                .Options);

        private readonly SquadRepository _repository;
        private readonly Guid _squad = Guid.NewGuid();
        private readonly Guid _otherSquad = Guid.NewGuid();

        public SquadRepositoryTests()
        {
            _repository = new SquadRepository(_context);
        }

        private Task Grant(Guid squadId, string userId, string source, int xp) =>
            _repository.AddXpGrantAsync(new SquadXpGrant { SquadId = squadId, UserId = userId, Source = source, Xp = xp });

        [Fact]
        public async Task PendingRequests_ShouldBeTheUsersUnansweredOnes_WithTheirSquads_OldestFirst()
        {
            var swim = new Squad { Name = "Bơi" };
            var run = new Squad { Name = "Chạy" };
            var read = new Squad { Name = "Đọc" };
            _context.Squads.AddRange(swim, run, read);
            _context.SquadMembers.AddRange(
                new SquadMember { Squad = run, UserId = "minh", IsApproved = false, JoinedAt = new DateTime(2026, 9, 2, 0, 0, 0, DateTimeKind.Utc) },
                new SquadMember { Squad = swim, UserId = "minh", IsApproved = false, JoinedAt = new DateTime(2026, 9, 1, 0, 0, 0, DateTimeKind.Utc) },
                new SquadMember { Squad = read, UserId = "minh", IsApproved = true },
                new SquadMember { Squad = run, UserId = "lan", IsApproved = false });
            await _context.SaveChangesAsync();

            var pending = await _repository.GetPendingRequestsOfUserAsync("minh");

            pending.Select(m => m.Squad!.Name).Should().Equal("Bơi", "Chạy");
        }

        [Fact]
        public async Task ASecondGrantFromTheSameSource_ShouldAddToTheRow_NotMakeAnother()
        {
            await Grant(_squad, "minh", "event:1", 10);
            await Grant(_squad, "minh", "event:1", 5);

            _context.SquadXpGrants.Should().ContainSingle().Which.Xp.Should().Be(15);
        }

        [Fact]
        public async Task ShouldFindOnlyThatMembersGrantsFromThatSource_AndRemoveThem()
        {
            await Grant(_squad, "minh", "event:1", 10);
            await Grant(_otherSquad, "minh", "event:1", 10);
            await Grant(_squad, "minh", "event:2", 7);
            await Grant(_squad, "lan", "event:1", 3);

            var found = await _repository.GetXpGrantsAsync("minh", "event:1");
            found.Select(g => g.SquadId).Should().BeEquivalentTo(new[] { _squad, _otherSquad });

            await _repository.RemoveXpGrantsAsync(found);
            _context.SquadXpGrants.Select(g => g.Xp).Should().BeEquivalentTo(new[] { 7, 3 });
        }
    }
}
