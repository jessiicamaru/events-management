using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.SquadEvents.Events;
using HabitTracker.Application.Features.Squads.Commands;
using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Application.Features.Squads.Queries;
using HabitTracker.Application.Tests.TestDoubles;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;
using Moq;
using Xunit;

namespace HabitTracker.Application.Tests.Features.Squads
{
    /// <summary>
    /// Who is in a squad, and what follows from joining, leaving or being removed: the squad's XP,
    /// its leader, whether it survives, and what the Web layer is told so it can update live chats
    /// and calendars.
    /// </summary>
    public class SquadMembershipTests
    {
        private readonly InMemorySquadRepository _squads = new();
        private readonly List<INotification> _published = new();
        private readonly Mock<IPublisher> _publisher = new();
        private readonly Mock<IUserRepository> _users = new();
        private readonly FixedTimeProvider _clock = new(new DateTime(2026, 9, 28, 7, 0, 0, DateTimeKind.Utc));
        private readonly Squad _squad;

        public SquadMembershipTests()
        {
            _squad = _squads.AddSquad();
            _publisher.Setup(p => p.Publish(It.IsAny<INotification>(), It.IsAny<CancellationToken>()))
                .Callback<INotification, CancellationToken>((n, _) => _published.Add(n))
                .Returns(Task.CompletedTask);
            _users.Setup(r => r.GetByIdAsync(It.IsAny<string>()))
                .ReturnsAsync((string id) => _squads.Users.GetValueOrDefault(id));
        }

        private static DateTime Day(int month, int day) => new(2026, month, day, 0, 0, 0, DateTimeKind.Utc);

        private Task Leave(string userId) =>
            new LeaveSquadCommandHandler(_squads, _publisher.Object)
                .Handle(new LeaveSquadCommand { SquadId = _squad.Id, UserId = userId }, CancellationToken.None);

        private IEnumerable<string> RemovedUsers() =>
            _published.OfType<SquadMembersRemovedEvent>().SelectMany(e => e.UserIds);

        // ── Reading a squad ──────────────────────────────────────────────────────────────

        [Fact]
        public async Task APendingRequest_ShouldNotSeeTheSquad()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "pending", approved: false);
            var query = new GetMySquadQueryHandler(_squads, Mock.Of<IHabitRepository>(), Mock.Of<IEventRepository>());

            (await query.Handle(new GetMySquadQuery { UserId = "pending", SquadId = _squad.Id }, CancellationToken.None))
                .Should().BeNull("it listed every member's email and XP to someone not yet let in");
            (await query.Handle(new GetMySquadQuery { UserId = "leader", SquadId = _squad.Id }, CancellationToken.None))
                .Should().NotBeNull();
        }

        [Fact]
        public async Task TheSquadsXp_ShouldBeWhatItsMembersEarnedInIt_NotTheirLifetimeXp()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole).User!.TotalXP = 900;
            _squad.TotalSquadXP = 40;

            var squad = await new GetMySquadQueryHandler(_squads, Mock.Of<IHabitRepository>(), Mock.Of<IEventRepository>())
                .Handle(new GetMySquadQuery { UserId = "leader", SquadId = _squad.Id }, CancellationToken.None);
            var list = await new GetMySquadsQueryHandler(_squads)
                .Handle(new GetMySquadsQuery { UserId = "leader" }, CancellationToken.None);

            squad!.TotalSquadXP.Should().Be(40);
            list.Single().TotalSquadXP.Should().Be(40);
        }

        // ── The XP ledger ────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Xp_ShouldGoOnlyToSquadsTheMemberContributesTo()
        {
            var muted = _squads.AddSquad("Đọc sách");
            var waiting = _squads.AddSquad("Bơi");
            _squads.AddMember(_squad, "minh");
            _squads.AddMember(muted, "minh", contributes: false);
            _squads.AddMember(waiting, "minh", approved: false);

            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", 10, XpSource.Event(Guid.NewGuid()));

            (_squad.TotalSquadXP, muted.TotalSquadXP, waiting.TotalSquadXP).Should().Be((10, 0, 0));
            _squads.Users["minh"].TotalXP.Should().Be(10);
        }

        [Fact]
        public async Task AnUndo_ShouldTakeBackFromTheSquadsThatGotIt_EvenAfterLeaving_AndNotFromOneJoinedSince()
        {
            var source = XpSource.Event(Guid.NewGuid());
            _squads.AddMember(_squad, "minh");
            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", 10, source);
            await _squads.RemoveMemberAsync(_squad.Id, "minh");
            var joinedSince = _squads.AddSquad("Đọc sách");
            _squads.AddMember(joinedSince, "minh");
            joinedSince.TotalSquadXP = 30;

            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", -10, source);

            _squad.TotalSquadXP.Should().Be(0, "the completion it counted was undone");
            joinedSince.TotalSquadXP.Should().Be(30, "it never had that XP: the refund used to go to the squads the member was in at the time of the undo");
            _squads.Grants.Should().BeEmpty();
        }

        [Fact]
        public async Task CompletingAgainAfterAnUndo_ShouldCountOnce()
        {
            var source = XpSource.Event(Guid.NewGuid());
            _squads.AddMember(_squad, "minh");

            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", 10, source);
            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", -10, source);
            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", 12, source);

            _squad.TotalSquadXP.Should().Be(12);
            _squads.Grants.Should().ContainSingle().Which.Xp.Should().Be(12);
        }

        // ── Leaving ──────────────────────────────────────────────────────────────────────

        [Fact]
        public async Task ALeaderWhoLeaves_ShouldHandTheSquadToWhoeverHasBeenInItLongest()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole, joinedAt: Day(1, 1));
            var newer = _squads.AddMember(_squad, "newer", joinedAt: Day(9, 1));
            var older = _squads.AddMember(_squad, "older", joinedAt: Day(3, 1));

            await Leave("leader");

            (older.Role, newer.Role).Should().Be((SquadMember.LeaderRole, SquadMember.MemberRole),
                "it used to be whichever row came first");
            RemovedUsers().Should().Equal("leader");
            _published.OfType<SquadCalendarUpdatedEvent>().Should().ContainSingle("the new leader may now edit the calendar");
        }

        [Fact]
        public async Task TheLastMemberToLeave_ShouldTakeTheSquadWithThem()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "pending", approved: false);

            await Leave("leader");

            _squads.Squads.Should().NotContain(_squad, "a squad nobody belongs to could never be led or deleted again");
            RemovedUsers().Should().BeEquivalentTo(new[] { "leader", "pending" });
        }

        [Fact]
        public async Task AMemberWhoLeaves_ShouldLeaveTheLeaderAndTheSquadsXpAlone()
        {
            var leader = _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "minh");
            await XpLedger.ApplyAsync(_users.Object, _squads, "minh", 10, XpSource.Event(Guid.NewGuid()));

            await Leave("minh");

            leader.Role.Should().Be(SquadMember.LeaderRole);
            _squad.TotalSquadXP.Should().Be(10, "a member who leaves leaves their share behind");
            RemovedUsers().Should().Equal("minh");
            _published.OfType<SquadCalendarUpdatedEvent>().Should().BeEmpty();
        }

        [Fact]
        public async Task APendingRequestThatIsWithdrawn_ShouldNotDeleteTheSquad()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "pending", approved: false);

            await Leave("pending");

            _squads.Squads.Should().Contain(_squad);
            _squads.Members.Select(m => m.UserId).Should().Equal("leader");
        }

        // ── Being removed ────────────────────────────────────────────────────────────────

        [Fact]
        public async Task AKick_ShouldBeAnnounced_SoTheirLiveChatEnds()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "minh");

            await new RejectMemberCommandHandler(_squads, _publisher.Object).Handle(
                new RejectMemberCommand { SquadId = _squad.Id, TargetUserId = "minh", ActionByUserId = "leader" }, CancellationToken.None);

            RemovedUsers().Should().Equal("minh");
        }

        [Fact]
        public async Task DeletingTheSquad_ShouldAnnounceEveryoneWhoWasInIt()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "minh");

            await new DeleteSquadCommandHandler(_squads, _publisher.Object).Handle(
                new DeleteSquadCommand { SquadId = _squad.Id, ActionByUserId = "leader" }, CancellationToken.None);

            RemovedUsers().Should().BeEquivalentTo(new[] { "leader", "minh" }, "their calendars still showed its sessions");
        }

        [Fact]
        public async Task ChangingTheLeader_ShouldTellMembersToReloadTheCalendar()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "minh");

            await new ChangeLeaderCommandHandler(_squads, _publisher.Object).Handle(
                new ChangeLeaderCommand { SquadId = _squad.Id, TargetUserId = "minh", ActionByUserId = "leader" }, CancellationToken.None);

            _published.OfType<SquadCalendarUpdatedEvent>().Should().ContainSingle(
                "the old leader's app kept offering edit, which then failed");
        }

        // ── Joining ──────────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Approval_ShouldBeWhenMembershipStarts()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            var request = _squads.AddMember(_squad, "minh", approved: false, joinedAt: Day(9, 1));

            await new ApproveMemberCommandHandler(_squads, _clock, _publisher.Object).Handle(
                new ApproveMemberCommand { SquadId = _squad.Id, TargetUserId = "minh", ActionByUserId = "leader" }, CancellationToken.None);

            request.IsApproved.Should().BeTrue();
            request.JoinedAt.Should().Be(_clock.UtcNow, "sessions held while they waited are not theirs to check in to");
        }

        // ── Telling the apps ─────────────────────────────────────────────────────────────

        public static IEnumerable<object[]> ChangesMembersSee() => new[]
        {
            new object[] { "someone joins", (Func<SquadMembershipTests, Task>)(t => t.Join("an")) },
            new object[] { "someone asks to join", (Func<SquadMembershipTests, Task>)(t => { t._squad.RequireApproval = true; return t.Join("an"); }) },
            new object[] { "a request is approved", (Func<SquadMembershipTests, Task>)(t => t.Approve("new")) },
            new object[] { "a member is removed", (Func<SquadMembershipTests, Task>)(t => t.Kick("minh")) },
            new object[] { "a member leaves", (Func<SquadMembershipTests, Task>)(t => t.Leave("minh")) },
            new object[] { "a request is withdrawn", (Func<SquadMembershipTests, Task>)(t => t.Leave("new")) },
            new object[] { "the leader changes", (Func<SquadMembershipTests, Task>)(t => t.HandOver("minh")) },
            new object[] { "the settings change", (Func<SquadMembershipTests, Task>)(t => t.Rename("Chạy tối")) },
            new object[] { "a member changes their own settings", (Func<SquadMembershipTests, Task>)(t => t.Mute("minh")) },
            new object[] { "a nickname changes", (Func<SquadMembershipTests, Task>)(t => t.Nickname("minh", "Minh béo")) },
        };

        [Theory]
        [MemberData(nameof(ChangesMembersSee))]
        public async Task EveryChangeMembersSee_ShouldBeAnnounced_SoTheirAppsReload(string change, Func<SquadMembershipTests, Task> act)
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "minh");
            _squads.AddMember(_squad, "new", approved: false);

            await act(this);

            _published.OfType<SquadChangedEvent>().Should().ContainSingle(change + " left other screens stale")
                .Which.SquadId.Should().Be(_squad.Id);
        }

        private Task Join(string userId) => new JoinSquadCommandHandler(_squads, _publisher.Object)
            .Handle(new JoinSquadCommand { SquadId = _squad.Id, UserId = userId }, CancellationToken.None);

        private Task Approve(string userId) => new ApproveMemberCommandHandler(_squads, _clock, _publisher.Object)
            .Handle(new ApproveMemberCommand { SquadId = _squad.Id, TargetUserId = userId, ActionByUserId = "leader" }, CancellationToken.None);

        private Task Kick(string userId) => new RejectMemberCommandHandler(_squads, _publisher.Object)
            .Handle(new RejectMemberCommand { SquadId = _squad.Id, TargetUserId = userId, ActionByUserId = "leader" }, CancellationToken.None);

        private Task HandOver(string userId) => new ChangeLeaderCommandHandler(_squads, _publisher.Object)
            .Handle(new ChangeLeaderCommand { SquadId = _squad.Id, TargetUserId = userId, ActionByUserId = "leader" }, CancellationToken.None);

        private Task Rename(string name) => new UpdateSquadSettingsCommandHandler(_squads, _publisher.Object)
            .Handle(new UpdateSquadSettingsCommand { SquadId = _squad.Id, ActionByUserId = "leader", Name = name, MaxMembers = 5 }, CancellationToken.None);

        private Task Mute(string userId) => new UpdateMemberSettingsCommandHandler(_squads, _publisher.Object)
            .Handle(new UpdateMemberSettingsCommand { SquadId = _squad.Id, UserId = userId, IsMuted = true, XpContributionEnabled = true }, CancellationToken.None);

        private Task Nickname(string userId, string nickname) => new ChangeMemberNicknameCommandHandler(_squads, _publisher.Object)
            .Handle(new ChangeMemberNicknameCommand { SquadId = _squad.Id, TargetUserId = userId, ActionByUserId = "leader", NewNickname = nickname }, CancellationToken.None);

        [Fact]
        public async Task ARefusedChange_ShouldAnnounceNothing()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            _squads.AddMember(_squad, "minh");

            await ((Func<Task>)(() => Rename(""))).Should().ThrowAsync<Exception>();

            _published.Should().BeEmpty();
        }

        [Fact]
        public async Task OwnSettings_ShouldHoldANicknameToTheSameLimit()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            var minh = _squads.AddMember(_squad, "minh");

            var act = () => new UpdateMemberSettingsCommandHandler(_squads, _publisher.Object).Handle(new UpdateMemberSettingsCommand
            {
                SquadId = _squad.Id, UserId = "minh", Nickname = new string('x', SquadMember.MaxNicknameLength + 1),
            }, CancellationToken.None);

            await act.Should().ThrowAsync<Exception>().WithMessage("*at most 30*");
            minh.Nickname.Should().BeNull();
        }

        // ── Waiting to join ──────────────────────────────────────────────────────────────

        [Fact]
        public async Task ARequester_ShouldSeeTheRequestsStillWaiting_AndOnlyThose()
        {
            var other = _squads.AddSquad("Bơi");
            _squads.AddMember(_squad, "minh", approved: false, joinedAt: Day(9, 2));
            _squads.AddMember(other, "minh", approved: false, joinedAt: Day(9, 1));
            _squads.AddMember(_squads.AddSquad("Đọc sách"), "minh");
            _squads.AddMember(_squad, "lan", approved: false);

            var pending = await new GetMyPendingRequestsQueryHandler(_squads)
                .Handle(new GetMyPendingRequestsQuery("minh"), CancellationToken.None);

            pending.Select(p => p.SquadName).Should().Equal("Bơi", "Chạy sáng");
            pending[1].RequestedAt.Should().Be(Day(9, 2));
        }

        // ── Names ────────────────────────────────────────────────────────────────────────

        [Theory]
        [InlineData("   ")]
        [InlineData("")]
        public async Task ASquad_ShouldNeedAName(string name)
        {
            var act = () => new CreateSquadCommandHandler(_squads).Handle(
                new CreateSquadCommand { Name = name, MaxMembers = 5, AdminUserId = "leader" }, CancellationToken.None);

            await act.Should().ThrowAsync<Exception>().WithMessage("*needs a name*");
            _squads.Squads.Should().ContainSingle("only the one made in the constructor");
        }

        [Fact]
        public async Task ASquadsName_ShouldBeTrimmed_AndNotTooLong()
        {
            var created = await new CreateSquadCommandHandler(_squads).Handle(
                new CreateSquadCommand { Name = "  Chạy sáng  ", MaxMembers = 5, AdminUserId = "leader" }, CancellationToken.None);
            created.Name.Should().Be("Chạy sáng");

            var act = () => new UpdateSquadSettingsCommandHandler(_squads, _publisher.Object).Handle(new UpdateSquadSettingsCommand
            {
                SquadId = created.Id, ActionByUserId = "leader", Name = new string('x', Squad.MaxNameLength + 1), MaxMembers = 5,
            }, CancellationToken.None);
            await act.Should().ThrowAsync<Exception>().WithMessage("*at most 50*");
            created.Name.Should().Be("Chạy sáng");
        }

        [Fact]
        public async Task ANickname_ShouldNotBeTooLong()
        {
            _squads.AddMember(_squad, "leader", SquadMember.LeaderRole);
            var minh = _squads.AddMember(_squad, "minh");

            var act = () => new ChangeMemberNicknameCommandHandler(_squads, _publisher.Object).Handle(new ChangeMemberNicknameCommand
            {
                SquadId = _squad.Id, TargetUserId = "minh", ActionByUserId = "leader",
                NewNickname = new string('x', SquadMember.MaxNicknameLength + 1),
            }, CancellationToken.None);

            await act.Should().ThrowAsync<Exception>().WithMessage("*at most 30*");
            minh.Nickname.Should().BeNull();
        }
    }
}
