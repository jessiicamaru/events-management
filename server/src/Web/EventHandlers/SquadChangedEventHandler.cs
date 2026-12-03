using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Domain.Interfaces;
using HabitTracker.Web.Hubs;
using MediatR;
using Microsoft.AspNetCore.SignalR;

namespace HabitTracker.Web.EventHandlers
{
    /// <summary>
    /// Tells everyone with a row in a squad — members and those waiting to join — that it changed,
    /// so their apps reload it. Sent to the users rather than the squad's hub group, which a client
    /// joins only while the squad's chat is open.
    /// </summary>
    public class SquadChangedEventHandler : INotificationHandler<SquadChangedEvent>
    {
        public const string MethodName = "SquadChanged";

        private readonly IHubContext<SocialHub> _hubContext;
        private readonly ISquadRepository _squads;

        public SquadChangedEventHandler(IHubContext<SocialHub> hubContext, ISquadRepository squads)
        {
            _hubContext = hubContext;
            _squads = squads;
        }

        public async Task Handle(SquadChangedEvent notification, CancellationToken cancellationToken)
        {
            var users = (await _squads.GetSquadMembersAsync(notification.SquadId)).Select(m => m.UserId).ToList();
            if (users.Count == 0) return;

            await _hubContext.Clients.Users(users)
                .SendAsync(MethodName, notification.SquadId.ToString(), cancellationToken);
        }
    }
}
