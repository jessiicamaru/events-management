using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Squads.Queries
{
    /// <summary>A request to join that is still waiting for the squad's leader.</summary>
    public sealed record PendingSquadRequestDto(Guid SquadId, string SquadName, DateTime RequestedAt);

    /// <summary>
    /// The caller's unanswered requests to join. Squad lists show only approved memberships, so
    /// someone waiting had nowhere to see it, nor to withdraw it (which is leaving the squad).
    /// </summary>
    public sealed record GetMyPendingRequestsQuery(string UserId) : IRequest<IReadOnlyList<PendingSquadRequestDto>>;

    public class GetMyPendingRequestsQueryHandler : IRequestHandler<GetMyPendingRequestsQuery, IReadOnlyList<PendingSquadRequestDto>>
    {
        private readonly ISquadRepository _repository;

        public GetMyPendingRequestsQueryHandler(ISquadRepository repository)
        {
            _repository = repository;
        }

        public async Task<IReadOnlyList<PendingSquadRequestDto>> Handle(GetMyPendingRequestsQuery request, CancellationToken cancellationToken) =>
            (await _repository.GetPendingRequestsOfUserAsync(request.UserId))
                .Where(m => m.Squad != null)
                .Select(m => new PendingSquadRequestDto(m.SquadId, m.Squad!.Name, m.JoinedAt))
                .ToList();
    }
}
