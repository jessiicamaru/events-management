using System;
using System.Threading;
using System.Threading.Tasks;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Squads.Events;
using System.Linq;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Squads.Commands
{
    public class DeleteSquadCommand : IRequest
    {
        public Guid SquadId { get; set; }
        public string ActionByUserId { get; set; } = string.Empty;
    }

    public class DeleteSquadCommandHandler : IRequestHandler<DeleteSquadCommand>
    {
        private readonly ISquadRepository _repository;
        private readonly IPublisher _publisher;

        public DeleteSquadCommandHandler(ISquadRepository repository, IPublisher publisher)
        {
            _repository = repository;
            _publisher = publisher;
        }

        public async Task Handle(DeleteSquadCommand request, CancellationToken cancellationToken)
        {
            var callerMembership = await _repository.GetMembershipAsync(request.SquadId, request.ActionByUserId);
            if (!SquadAccess.CanManage(callerMembership))
            {
                throw new Exception("Only approved Leaders can delete the squad");
            }

            var squad = await _repository.GetSquadByIdAsync(request.SquadId);
            if (squad == null)
            {
                throw new Exception("Squad not found");
            }

            // Read before the delete takes the rows with it.
            var members = (await _repository.GetSquadMembersAsync(request.SquadId)).Select(m => m.UserId).ToList();
            await _repository.DeleteSquadAsync(request.SquadId);
            await _publisher.Publish(new SquadMembersRemovedEvent(request.SquadId, members), cancellationToken);
        }
    }
}
