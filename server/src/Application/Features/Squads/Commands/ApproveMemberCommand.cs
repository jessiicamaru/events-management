using System;
using System.Threading;
using System.Threading.Tasks;
using HabitTracker.Application.Common;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Squads.Commands
{
    public class ApproveMemberCommand : IRequest
    {
        public Guid SquadId { get; set; }
        public string TargetUserId { get; set; } = string.Empty;
        public string ActionByUserId { get; set; } = string.Empty;
    }

    public class ApproveMemberCommandHandler : IRequestHandler<ApproveMemberCommand>
    {
        private readonly ISquadRepository _repository;
        private readonly TimeProvider _clock;

        public ApproveMemberCommandHandler(ISquadRepository repository, TimeProvider clock)
        {
            _repository = repository;
            _clock = clock;
        }

        public async Task Handle(ApproveMemberCommand request, CancellationToken cancellationToken)
        {
            var callerMembership = await _repository.GetMembershipAsync(request.SquadId, request.ActionByUserId);
            if (!SquadAccess.CanManage(callerMembership))
            {
                throw new Exception("Only approved Leaders can approve members");
            }

            var targetMembership = await _repository.GetMembershipAsync(request.SquadId, request.TargetUserId);
            if (targetMembership == null) throw new Exception("Join request not found");
            if (targetMembership.IsApproved) throw new Exception("User is already approved");

            var squad = await _repository.GetSquadByIdAsync(request.SquadId);
            if (squad == null) throw new Exception("Squad not found");

            var count = await _repository.GetMemberCountAsync(request.SquadId);
            if (count >= squad.MaxMembers) throw new Exception("Squad is full. Cannot approve.");

            targetMembership.IsApproved = true;
            // Membership starts now, not when they asked: a session the squad held while they
            // waited is not one they can check in to (SquadEventRules.CheckInWindow).
            targetMembership.JoinedAt = _clock.GetUtcNow().UtcDateTime;
            await _repository.UpdateMemberAsync(targetMembership);
        }
    }
}
