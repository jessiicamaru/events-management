using System.Globalization;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Assistant.Scheduling;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Assistant.Queries
{
    public sealed record AiSettingsDto(bool AssistantEnabled, bool AlwaysConfirm, DateTime? ConsentedAt, bool ServerConfigured)
    {
        public static AiSettingsDto From(UserAiSettings? settings, bool serverConfigured = true) => new(
            settings?.AssistantEnabled ?? false,
            settings?.AlwaysConfirm ?? false,
            settings?.ConsentedAt,
            serverConfigured);
    }

    /// <summary>
    /// A message as the app shows it. Tool steps are listed by name only; their raw results
    /// are for the model. A tool step that proposed something carries the proposals, so the
    /// history shows their cards — with their current state — where they were made.
    /// </summary>
    public sealed record AssistantMessageDto(
        Guid Id,
        string Role,
        string? Content,
        string? ToolName,
        DateTime CreatedAt,
        IReadOnlyList<AssistantProposalDto>? Proposals = null);

    /// <summary>A proposal as the app's card shows it.</summary>
    /// <param name="Status"><see cref="AssistantProposalStatus"/>.</param>
    /// <param name="Start">"HH:mm", local. For a move, the new time; for a delete, the session's.</param>
    /// <param name="End">"HH:mm", local.</param>
    /// <param name="Days">1 = Monday … 7 = Sunday. Empty for a move or delete: those are one session.</param>
    /// <param name="FirstDate">"yyyy-MM-dd": the first day of a create, the new day of a move, the day of a delete.</param>
    /// <param name="HabitName">The habit it belongs to; for a create, null when adding makes a new one.</param>
    /// <param name="Kind"><see cref="AssistantProposalKind"/>.</param>
    /// <param name="FromDate">For a move, the session's day before it, "yyyy-MM-dd".</param>
    /// <param name="FromStart">For a move, "HH:mm", local.</param>
    /// <param name="FromEnd">For a move, "HH:mm", local.</param>
    public sealed record AssistantProposalDto(
        Guid Id,
        string Status,
        string Title,
        string Start,
        string End,
        IReadOnlyList<int> Days,
        string FirstDate,
        IReadOnlyList<ScheduleConflict> Conflicts,
        string? HabitName,
        string Kind = AssistantProposalKind.Create,
        string? FromDate = null,
        string? FromStart = null,
        string? FromEnd = null)
    {
        public static AssistantProposalDto From(AssistantProposal proposal)
        {
            if (proposal.Kind == AssistantProposalKind.Create)
            {
                var plan = ScheduleProposal.FromJson(proposal.PayloadJson);
                return new AssistantProposalDto(
                    proposal.Id, proposal.Status, plan.Title, plan.StartLocal, plan.EndLocal,
                    plan.Days, plan.FirstDate, plan.Conflicts, plan.HabitName);
            }

            var change = SessionChange.FromJson(proposal.PayloadJson);
            var offset = StreakCalculator.DefaultDayBoundaryOffset;
            var from = Local(change.FromStartUtc, offset);
            var fromEnd = Local(change.FromEndUtc, offset);
            var isMove = proposal.Kind == AssistantProposalKind.Move && change.ToStartUtc != null;
            var start = isMove ? Local(change.ToStartUtc!.Value, offset) : from;
            var end = isMove ? Local(change.ToEndUtc!.Value, offset) : fromEnd;

            return new AssistantProposalDto(
                proposal.Id, proposal.Status, change.Title, Time(start), Time(end),
                Array.Empty<int>(), Day(start), change.Conflicts, change.HabitName,
                proposal.Kind,
                FromDate: isMove ? Day(from) : null,
                FromStart: isMove ? Time(from) : null,
                FromEnd: isMove ? Time(fromEnd) : null);
        }

        private static DateTime Local(DateTime utc, TimeSpan offset) => RecurrenceExceptions.ToUtc(utc) + offset;

        private static string Time(DateTime local) => local.ToString("HH:mm", CultureInfo.InvariantCulture);

        private static string Day(DateTime local) => local.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    }

    public sealed record AssistantConversationDto(Guid Id, DateTime CreatedAt, DateTime UpdatedAt);

    public record GetAiSettingsQuery(string UserId) : IRequest<AiSettingsDto>;

    public class GetAiSettingsQueryHandler : IRequestHandler<GetAiSettingsQuery, AiSettingsDto>
    {
        private readonly IAssistantRepository _repository;
        private readonly AssistantOptions _options;

        public GetAiSettingsQueryHandler(IAssistantRepository repository, AssistantOptions options)
        {
            _repository = repository;
            _options = options;
        }

        public async Task<AiSettingsDto> Handle(GetAiSettingsQuery request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            return AiSettingsDto.From(await _repository.GetSettingsAsync(request.UserId), _options.IsConfigured);
        }
    }

    public record GetAssistantConversationsQuery(string UserId) : IRequest<IReadOnlyList<AssistantConversationDto>>;

    public class GetAssistantConversationsQueryHandler
        : IRequestHandler<GetAssistantConversationsQuery, IReadOnlyList<AssistantConversationDto>>
    {
        public const int Limit = 20;

        private readonly IAssistantRepository _repository;

        public GetAssistantConversationsQueryHandler(IAssistantRepository repository)
        {
            _repository = repository;
        }

        public async Task<IReadOnlyList<AssistantConversationDto>> Handle(
            GetAssistantConversationsQuery request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            var conversations = await _repository.GetConversationsAsync(request.UserId, Limit);
            return conversations.Select(c => new AssistantConversationDto(c.Id, c.CreatedAt, c.UpdatedAt)).ToList();
        }
    }

    /// <summary>A conversation's messages; null when it is not the caller's.</summary>
    public record GetAssistantMessagesQuery(string UserId, Guid ConversationId)
        : IRequest<IReadOnlyList<AssistantMessageDto>?>;

    public class GetAssistantMessagesQueryHandler
        : IRequestHandler<GetAssistantMessagesQuery, IReadOnlyList<AssistantMessageDto>?>
    {
        private readonly IAssistantRepository _repository;

        public GetAssistantMessagesQueryHandler(IAssistantRepository repository)
        {
            _repository = repository;
        }

        public async Task<IReadOnlyList<AssistantMessageDto>?> Handle(
            GetAssistantMessagesQuery request, CancellationToken cancellationToken)
        {
            if (string.IsNullOrEmpty(request.UserId)) throw new ArgumentException("UserId is required.", nameof(request));

            if (await _repository.GetConversationAsync(request.ConversationId, request.UserId) == null) return null;

            var messages = await _repository.GetMessagesAsync(request.ConversationId);
            var proposals = (await _repository.GetProposalsAsync(request.ConversationId))
                .GroupBy(p => p.ToolCallId)
                .ToDictionary(g => g.Key, g => (IReadOnlyList<AssistantProposalDto>)g.Select(AssistantProposalDto.From).ToList());

            return messages
                // An assistant message that only called tools has nothing to show; its tool steps do.
                .Where(m => m.Role != AssistantRoles.Assistant || !string.IsNullOrWhiteSpace(m.Content))
                .Select(m => new AssistantMessageDto(
                    m.Id,
                    m.Role,
                    m.Role == AssistantRoles.Tool ? null : m.Content,
                    m.ToolName,
                    m.CreatedAt,
                    m.ToolCallId != null && proposals.TryGetValue(m.ToolCallId, out var made) ? made : null))
                .ToList();
        }
    }
}
