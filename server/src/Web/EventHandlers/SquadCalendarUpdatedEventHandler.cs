using HabitTracker.Application.Features.SquadEvents.Events;
using HabitTracker.Domain.Interfaces;
using HabitTracker.Web.Hubs;
using MediatR;
using Microsoft.AspNetCore.SignalR;

namespace HabitTracker.Web.EventHandlers
{
    /// <summary>
    /// Tells every approved member of a squad that its calendar changed, so their app reloads
    /// it. Sent to the users rather than the squad's hub group, which a client joins only while
    /// the squad's chat is open.
    /// </summary>
    public class SquadCalendarUpdatedEventHandler : INotificationHandler<SquadCalendarUpdatedEvent>
    {
        public const string MethodName = "SquadCalendarUpdated";

        private readonly IHubContext<SocialHub> _hubContext;
        private readonly ISquadRepository _squads;

        public SquadCalendarUpdatedEventHandler(IHubContext<SocialHub> hubContext, ISquadRepository squads)
        {
            _hubContext = hubContext;
            _squads = squads;
        }

        public async Task Handle(SquadCalendarUpdatedEvent notification, CancellationToken cancellationToken)
        {
            var members = (await _squads.GetSquadMembersAsync(notification.SquadId))
                .Where(m => m.IsApproved)
                .Select(m => m.UserId)
                .ToList();
            if (members.Count == 0) return;

            await _hubContext.Clients.Users(members)
                .SendAsync(MethodName, notification.SquadId.ToString(), cancellationToken);
        }
    }
}
