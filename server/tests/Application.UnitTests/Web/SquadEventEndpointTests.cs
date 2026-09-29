using System;
using System.Collections.Generic;
using System.Security.Claims;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Features.SquadEvents.Commands;
using HabitTracker.Application.Features.SquadEvents.Events;
using HabitTracker.Application.Features.SquadEvents.Queries;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using HabitTracker.Web.EventHandlers;
using HabitTracker.Web.Endpoints.V1;
using HabitTracker.Web.Hubs;
using MediatR;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.HttpResults;
using Microsoft.AspNetCore.SignalR;
using Moq;
using Xunit;

namespace HabitTracker.Application.Tests.Web
{
    public class SquadEventEndpointTests
    {
        private static ClaimsPrincipal SignedIn(string userId) =>
            new(new ClaimsIdentity(new[] { new Claim(ClaimTypes.NameIdentifier, userId) }, "test"));

        private static readonly SquadEventRequest Request = new(
            "Chạy bộ nhóm", new DateTime(2026, 9, 28, 23, 0, 0, DateTimeKind.Utc), new DateTime(2026, 9, 28, 23, 45, 0, DateTimeKind.Utc),
            "RRULE:FREQ=DAILY", null, new List<int> { 15 }, SquadId: Guid.NewGuid());

        [Fact]
        public async Task Create_ShouldActAsTheUserInTheToken()
        {
            var sender = new Mock<ISender>();
            CreateSquadEventCommand? sent = null;
            sender.Setup(s => s.Send(It.IsAny<CreateSquadEventCommand>(), It.IsAny<CancellationToken>()))
                .Callback<IRequest<SquadEventResult>, CancellationToken>((c, _) => sent = (CreateSquadEventCommand)c)
                .ReturnsAsync(new SquadEventResult(SquadEventOutcome.Done, Guid.NewGuid()));

            var response = await new SquadEvents().Create(sender.Object, SignedIn("user-1"), Request);

            response.Result.Should().BeOfType<Ok<SquadEventActionDto>>();
            sent!.CallerUserId.Should().Be("user-1");
            sent.SquadId.Should().Be(Request.SquadId!.Value);
            sent.RecurrenceRule.Should().Be("RRULE:FREQ=DAILY");
        }

        [Theory]
        [InlineData(SquadEventOutcome.NotFound, typeof(NotFound))]
        [InlineData(SquadEventOutcome.Forbidden, typeof(ForbidHttpResult))]
        [InlineData(SquadEventOutcome.Invalid, typeof(ProblemHttpResult))]
        public async Task Update_ShouldAnswerEachRefusalWithItsOwnResult(SquadEventOutcome outcome, Type expected)
        {
            var sender = new Mock<ISender>();
            sender.Setup(s => s.Send(It.IsAny<UpdateSquadEventCommand>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new SquadEventResult(outcome, Error: "why"));

            var response = await new SquadEvents().Update(Guid.NewGuid(), sender.Object, SignedIn("user-1"), Request);

            response.Result.Should().BeOfType(expected);
        }

        [Fact]
        public async Task CheckIn_ShouldReturnTheXpItGranted()
        {
            var sender = new Mock<ISender>();
            var id = Guid.NewGuid();
            CheckInSquadEventCommand? sent = null;
            sender.Setup(s => s.Send(It.IsAny<CheckInSquadEventCommand>(), It.IsAny<CancellationToken>()))
                .Callback<IRequest<SquadEventResult>, CancellationToken>((c, _) => sent = (CheckInSquadEventCommand)c)
                .ReturnsAsync(new SquadEventResult(SquadEventOutcome.Done, id, AwardedXp: 10));

            var response = await new SquadEvents().CheckIn(id, new DateOnly(2026, 9, 28), sender.Object, SignedIn("user-1"));

            response.Result.Should().BeOfType<Ok<SquadEventActionDto>>().Which.Value!.AwardedXp.Should().Be(10);
            sent.Should().Be(new CheckInSquadEventCommand("user-1", id, new DateOnly(2026, 9, 28)));
        }

        [Fact]
        public async Task CheckTask_And_UncheckTask_ShouldActForTheUserInTheToken()
        {
            var sender = new Mock<ISender>();
            var sent = new List<SetSquadEventTaskCheckCommand>();
            sender.Setup(s => s.Send(It.IsAny<SetSquadEventTaskCheckCommand>(), It.IsAny<CancellationToken>()))
                .Callback<IRequest<SquadEventResult>, CancellationToken>((c, _) => sent.Add((SetSquadEventTaskCheckCommand)c))
                .ReturnsAsync(new SquadEventResult(SquadEventOutcome.Done, Guid.NewGuid()));
            var (id, taskId, day) = (Guid.NewGuid(), Guid.NewGuid(), new DateOnly(2026, 9, 28));

            await new SquadEvents().CheckTask(id, taskId, day, sender.Object, SignedIn("user-1"));
            await new SquadEvents().UncheckTask(id, taskId, day, sender.Object, SignedIn("user-1"));

            sent.Should().Equal(
                new SetSquadEventTaskCheckCommand("user-1", id, taskId, day, true),
                new SetSquadEventTaskCheckCommand("user-1", id, taskId, day, false));
        }

        [Theory]
        [InlineData(0)]
        [InlineData(63)]
        public async Task GetSessions_ShouldRefuseARangeThatIsEmptyOrTooWide(int days)
        {
            var from = new DateTime(2026, 9, 28, 0, 0, 0, DateTimeKind.Utc);

            var response = await new SquadEvents().GetSessions(new Mock<ISender>().Object, SignedIn("user-1"), from, from.AddDays(days), null);

            response.Result.Should().BeOfType<ProblemHttpResult>().Which.StatusCode.Should().Be(StatusCodes.Status400BadRequest);
        }

        [Fact]
        public async Task CalendarUpdated_ShouldBePushedToEveryApprovedMember_AndNotAPendingOne()
        {
            var squadId = Guid.NewGuid();
            var squads = new Mock<ISquadRepository>();
            squads.Setup(r => r.GetSquadMembersAsync(squadId)).ReturnsAsync(new List<SquadMember>
            {
                new() { SquadId = squadId, UserId = "a", IsApproved = true },
                new() { SquadId = squadId, UserId = "b", IsApproved = true },
                new() { SquadId = squadId, UserId = "c", IsApproved = false },
            });
            var proxy = new Mock<IClientProxy>();
            IReadOnlyList<string>? pushedTo = null;
            var clients = new Mock<IHubClients>();
            clients.Setup(c => c.Users(It.IsAny<IReadOnlyList<string>>()))
                .Callback<IReadOnlyList<string>>(ids => pushedTo = ids)
                .Returns(proxy.Object);
            var hub = new Mock<IHubContext<SocialHub>>();
            hub.Setup(h => h.Clients).Returns(clients.Object);

            await new SquadCalendarUpdatedEventHandler(hub.Object, squads.Object)
                .Handle(new SquadCalendarUpdatedEvent(squadId), CancellationToken.None);

            pushedTo.Should().BeEquivalentTo(new[] { "a", "b" });
            proxy.Verify(p => p.SendCoreAsync(
                SquadCalendarUpdatedEventHandler.MethodName,
                It.Is<object?[]>(args => (string)args[0]! == squadId.ToString()),
                It.IsAny<CancellationToken>()), Times.Once);
        }
    }
}
