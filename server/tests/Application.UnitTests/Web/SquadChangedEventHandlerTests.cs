using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using HabitTracker.Web.EventHandlers;
using HabitTracker.Web.Hubs;
using Microsoft.AspNetCore.SignalR;
using Moq;
using Xunit;

namespace HabitTracker.Application.Tests.Web
{
    public class SquadChangedEventHandlerTests
    {
        [Fact]
        public async Task TellsEveryoneWithARowInTheSquad_TheOnesWaitingToJoinIncluded()
        {
            var squadId = Guid.NewGuid();
            var squads = new Mock<ISquadRepository>();
            squads.Setup(r => r.GetSquadMembersAsync(squadId)).ReturnsAsync(new List<SquadMember>
            {
                new() { SquadId = squadId, UserId = "leader", IsApproved = true },
                new() { SquadId = squadId, UserId = "waiting", IsApproved = false },
            });
            var proxy = new Mock<IClientProxy>();
            IReadOnlyList<string>? pushedTo = null;
            var clients = new Mock<IHubClients>();
            clients.Setup(c => c.Users(It.IsAny<IReadOnlyList<string>>()))
                .Callback<IReadOnlyList<string>>(ids => pushedTo = ids)
                .Returns(proxy.Object);
            var hub = new Mock<IHubContext<SocialHub>>();
            hub.Setup(h => h.Clients).Returns(clients.Object);

            await new SquadChangedEventHandler(hub.Object, squads.Object)
                .Handle(new SquadChangedEvent(squadId), CancellationToken.None);

            pushedTo.Should().BeEquivalentTo(new[] { "leader", "waiting" },
                "a request that is approved has to reach the app of whoever made it");
            proxy.Verify(p => p.SendCoreAsync(
                SquadChangedEventHandler.MethodName,
                It.Is<object?[]>(args => (string)args[0]! == squadId.ToString()),
                It.IsAny<CancellationToken>()), Times.Once);
        }
    }
}
