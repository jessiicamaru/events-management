using System;
using System.Threading;
using System.Threading.Tasks;
using HabitTracker.Application.Features.SquadEvents.Events;
using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;
using System.Linq;

namespace HabitTracker.Application.Features.Squads.Commands
{
    public class LeaveSquadCommand : IRequest
    {
        public Guid SquadId { get; set; }
        public string UserId { get; set; } = string.Empty;
    }

    /// <summary>
    /// The caller leaves the squad. A leader hands the squad to the member who has been in it
    /// longest; the last member to leave takes the squad with them, since a squad nobody belongs to
    /// can never be led, joined through approval or deleted again.
    /// </summary>
    public class LeaveSquadCommandHandler : IRequestHandler<LeaveSquadCommand>
    {
        private readonly ISquadRepository _repository;
        private readonly IPublisher _publisher;

        public LeaveSquadCommandHandler(ISquadRepository repository, IPublisher publisher)
        {
            _repository = repository;
            _publisher = publisher;
        }

        public async Task Handle(LeaveSquadCommand request, CancellationToken cancellationToken)
        {
            var membership = await _repository.GetMembershipAsync(request.SquadId, request.UserId);
            if (membership == null) throw new Exception("You are not a member of this squad");

            var members = await _repository.GetSquadMembersAsync(request.SquadId);
            var others = members.Where(m => m.IsApproved && m.UserId != request.UserId).ToList();

            if (membership.IsApproved && others.Count == 0)
            {
                // Pending requests go with it: nobody would be left to answer them.
                await _repository.DeleteSquadAsync(request.SquadId);
                await _publisher.Publish(
                    new SquadMembersRemovedEvent(request.SquadId, members.Select(m => m.UserId).ToList()), cancellationToken);
                return;
            }

            var leaderChanged = false;
            if (membership.Role == SquadMember.LeaderRole && others.All(m => m.Role != SquadMember.LeaderRole))
            {
                var nextLeader = others.OrderBy(m => m.JoinedAt).First();
                nextLeader.Role = SquadMember.LeaderRole;
                await _repository.UpdateMemberAsync(nextLeader);
                leaderChanged = true;
            }

            await _repository.RemoveMemberAsync(request.SquadId, request.UserId);
            await _publisher.Publish(new SquadMembersRemovedEvent(request.SquadId, new[] { request.UserId }), cancellationToken);
            await _publisher.Publish(new SquadChangedEvent(request.SquadId), cancellationToken);
            // The new leader may now edit the calendar, and their app should show it.
            if (leaderChanged) await _publisher.Publish(new SquadCalendarUpdatedEvent(request.SquadId), cancellationToken);
        }
    }
}
