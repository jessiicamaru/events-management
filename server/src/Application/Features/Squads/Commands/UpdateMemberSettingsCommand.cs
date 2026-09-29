using System;
using System.Threading;
using System.Threading.Tasks;
using HabitTracker.Application.Features.Squads.Events;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Squads.Commands
{
    public class UpdateMemberSettingsCommand : IRequest
    {
        public Guid SquadId { get; set; }
        public string UserId { get; set; } = string.Empty;
        public string? Nickname { get; set; }
        public bool IsMuted { get; set; }
        public bool XpContributionEnabled { get; set; }
    }

    public class UpdateMemberSettingsCommandHandler : IRequestHandler<UpdateMemberSettingsCommand>
    {
        private readonly ISquadRepository _repository;
        private readonly IPublisher _publisher;

        public UpdateMemberSettingsCommandHandler(ISquadRepository repository, IPublisher publisher)
        {
            _repository = repository;
            _publisher = publisher;
        }

        public async Task Handle(UpdateMemberSettingsCommand request, CancellationToken cancellationToken)
        {
            var membership = await _repository.GetMembershipAsync(request.SquadId, request.UserId);
            if (membership == null || !membership.IsApproved)
            {
                throw new Exception("Membership not found or not approved");
            }

            // The same limit as renaming a member (SquadRules): this path had none.
            membership.Nickname = SquadRules.Nickname(request.Nickname);
            membership.IsMuted = request.IsMuted;
            membership.XpContributionEnabled = request.XpContributionEnabled;

            await _repository.UpdateMemberAsync(membership);
            await _publisher.Publish(new SquadChangedEvent(request.SquadId), cancellationToken);
        }
    }
}
