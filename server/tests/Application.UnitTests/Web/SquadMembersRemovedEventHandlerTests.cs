using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Web.EventHandlers;
using HabitTracker.Web.Hubs;
using Microsoft.AspNetCore.SignalR;
using Moq;
using Xunit;

namespace HabitTracker.Application.Tests.Web
{
    /// <summary>
    /// Someone who leaves a squad, or is removed from it, stops receiving its live chat at once —
    /// they kept getting every message until they reconnected — and their app drops its calendar.
    /// </summary>
    public class SquadMembersRemovedEventHandlerTests
    {
        private static readonly Guid SquadId = Guid.NewGuid();

        private readonly SquadChatConnections _connections = new();
        private readonly Mock<IGroupManager> _groups = new();
        private readonly Mock<IClientProxy> _users = new();
        private IReadOnlyList<string>? _pushedTo;

        private SquadMembersRemovedEventHandler Handler()
        {
            var clients = new Mock<IHubClients>();
            clients.Setup(c => c.Users(It.IsAny<IReadOnlyList<string>>()))
                .Callback<IReadOnlyList<string>>(ids => _pushedTo = ids)
                .Returns(_users.Object);
            var hub = new Mock<IHubContext<SocialHub>>();
            hub.Setup(h => h.Clients).Returns(clients.Object);
            hub.Setup(h => h.Groups).Returns(_groups.Object);
            return new SquadMembersRemovedEventHandler(hub.Object, _connections);
        }

        [Fact]
        public async Task TakesEveryConnectionOfTheRemovedMemberOutOfTheChat_AndNoOneElses()
        {
            var otherSquad = Guid.NewGuid();
            _connections.Joined("phone", "minh", SquadId);
            _connections.Joined("tablet", "minh", SquadId);
            _connections.Joined("lan-phone", "lan", SquadId);
            _connections.Joined("phone", "minh", otherSquad);

            await Handler().Handle(new SquadMembersRemovedEvent(SquadId, new[] { "minh" }), CancellationToken.None);

            var group = SocialHub.GroupName(SquadId);
            _groups.Verify(g => g.RemoveFromGroupAsync("phone", group, It.IsAny<CancellationToken>()), Times.Once);
            _groups.Verify(g => g.RemoveFromGroupAsync("tablet", group, It.IsAny<CancellationToken>()), Times.Once);
            _groups.Verify(g => g.RemoveFromGroupAsync("lan-phone", It.IsAny<string>(), It.IsAny<CancellationToken>()), Times.Never);
            _connections.Remove("minh", otherSquad).Should().Equal(new[] { "phone" }, "still in the other squad's chat");
        }

        [Fact]
        public async Task TellsTheirAppsToReloadTheSquadCalendars()
        {
            await Handler().Handle(new SquadMembersRemovedEvent(SquadId, new[] { "minh", "lan" }), CancellationToken.None);

            _pushedTo.Should().BeEquivalentTo(new[] { "minh", "lan" });
            _users.Verify(p => p.SendCoreAsync(
                SquadCalendarUpdatedEventHandler.MethodName,
                It.Is<object?[]>(args => (string)args[0]! == SquadId.ToString()),
                It.IsAny<CancellationToken>()), Times.Once);
        }
    }
}
