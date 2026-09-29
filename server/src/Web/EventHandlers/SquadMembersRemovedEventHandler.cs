using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Web.Hubs;
using MediatR;
using Microsoft.AspNetCore.SignalR;

namespace HabitTracker.Web.EventHandlers
{
    /// <summary>
    /// Takes people who are no longer in a squad out of its live chat, and tells their apps to
    /// reload the squad calendars they see, which no longer include this one.
    /// </summary>
    public class SquadMembersRemovedEventHandler : INotificationHandler<SquadMembersRemovedEvent>
    {
        private readonly IHubContext<SocialHub> _hubContext;
        private readonly SquadChatConnections _connections;

        public SquadMembersRemovedEventHandler(IHubContext<SocialHub> hubContext, SquadChatConnections connections)
        {
            _hubContext = hubContext;
            _connections = connections;
        }

        public async Task Handle(SquadMembersRemovedEvent notification, CancellationToken cancellationToken)
        {
            if (notification.UserIds.Count == 0) return;

            var group = SocialHub.GroupName(notification.SquadId);
            foreach (var userId in notification.UserIds)
            {
                foreach (var connection in _connections.Remove(userId, notification.SquadId))
                {
                    await _hubContext.Groups.RemoveFromGroupAsync(connection, group, cancellationToken);
                }
            }

            await _hubContext.Clients.Users(notification.UserIds)
                .SendAsync(SquadCalendarUpdatedEventHandler.MethodName, notification.SquadId.ToString(), cancellationToken);
        }
    }
}
