using System.Globalization;
using System.Text.Json;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Assistant.Harness;
using HabitTracker.Application.Features.Assistant.Scheduling;
using HabitTracker.Application.Features.Habits.Queries;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;

namespace HabitTracker.Application.Features.Assistant.Tools
{
    /// <summary>
    /// Suggests moving one session to another time, or deleting it, and records that as a
    /// proposal the app shows as a card. Writes nothing to the calendar: applying is the user's
    /// tap (<c>ApplyAssistantProposalCommand</c>).
    /// </summary>
    /// <remarks>
    /// One session at a time — a day of a repeating event, never the whole series, which stays
    /// something the user does in the calendar. A session already done is refused: moving or
    /// deleting it would take its progress along.
    /// </remarks>
    public class ProposeChangeTool : IAssistantTool
    {
        public const string MoveAction = "move";
        public const string DeleteAction = "delete";

        /// <summary>How far ahead a session can be moved; as far as <c>get_events</c> looks.</summary>
        public const int MaxDaysAhead = GetEventsTool.MaxRangeDays;

        /// <summary>Clashes listed for a move.</summary>
        public const int MaxConflictsListed = 6;

        private readonly ISender _sender;
        private readonly IAssistantRepository _repository;

        public ProposeChangeTool(ISender sender, IAssistantRepository repository)
        {
            _sender = sender;
            _repository = repository;
        }

        public string Name => "propose_change";

        public string Description =>
            "Propose moving ONE session to another time, or deleting it. Pass the eventId and start exactly as " +
            "get_events listed that session (for a day of a repeating event, that day's start). This does NOT change " +
            "anything: the app shows a card with a move or delete button, and only the user's tap does it. It never " +
            "changes a whole repeating series; for that, tell the user to edit the series in the calendar. Sessions " +
            "already done cannot be moved or deleted here.";

        public string ParametersSchemaJson => """
            {
              "type": "object",
              "properties": {
                "action": { "type": "string", "enum": ["move", "delete"] },
                "eventId": { "type": "string", "description": "The session's eventId from get_events." },
                "start": { "type": "string", "description": "The session's start from get_events, ISO 8601 with offset." },
                "newStart": { "type": "string", "description": "For move: the new start, ISO 8601 with offset. The length stays the same." }
              },
              "required": ["action", "eventId", "start"],
              "additionalProperties": false
            }
            """;

        public async Task<ToolResult> ExecuteAsync(ToolContext context, JsonElement arguments, CancellationToken cancellationToken)
        {
            var action = arguments.TryGetProperty("action", out var a) && a.ValueKind == JsonValueKind.String ? a.GetString() : null;
            if (action is not (MoveAction or DeleteAction)) return ToolResult.Error("'action' must be \"move\" or \"delete\".");

            if (!arguments.TryGetProperty("eventId", out var idValue) || idValue.ValueKind != JsonValueKind.String
                || !Guid.TryParse(idValue.GetString(), out var eventId))
            {
                return ToolResult.Error("'eventId' is required: the eventId get_events gave for the session.");
            }

            if (!ToolJson.TryGetInstant(arguments, "start", context.LocalOffset, out var start, out var error))
            {
                return ToolResult.Error(error!);
            }

            DateTime? newStart = null;
            if (action == MoveAction)
            {
                if (!ToolJson.TryGetInstant(arguments, "newStart", context.LocalOffset, out var parsed, out error))
                {
                    return ToolResult.Error(error!);
                }
                if (parsed <= context.NowUtc) return ToolResult.Error("'newStart' is in the past. Pick a time from now on.");
                if (parsed > context.NowUtc.AddDays(MaxDaysAhead))
                {
                    return ToolResult.Error($"'newStart' is more than {MaxDaysAhead} days ahead.");
                }
                newStart = parsed;
            }

            var from = Earliest(start, newStart).AddDays(-1);
            var to = Latest(start, newStart).AddDays(1);
            var occurrences = await SessionChange.OccurrencesAsync(
                _sender, context.UserId, from, to, context.LocalOffset, cancellationToken);

            var session = SessionChange.Locate(occurrences, eventId, start);
            if (session == null)
            {
                return ToolResult.Error("No session has that eventId at that start. Call get_events again and pass both exactly as listed.");
            }
            if (SessionChange.IsDone(session))
            {
                return ToolResult.Error("That session is already done; moving or deleting it would drop its progress. " +
                                        "If the user really wants to, they can do it in the calendar.");
            }
            if (newStart is { } target && Math.Abs((target - session.Start).TotalMinutes) < 1)
            {
                return ToolResult.Error("'newStart' is the session's current start.");
            }

            var length = session.End - session.Start;
            var conflicts = newStart is { } moveTo
                ? occurrences
                    .Where(o => o != session && o.Start < moveTo + length && o.End > moveTo)
                    .Select(o => new ScheduleConflict(Date(o.Start, context.LocalOffset), o.Event.Title))
                    .ToList()
                : new List<ScheduleConflict>();

            var habits = await _sender.Send(new GetHabitsQuery { UserId = context.UserId }, cancellationToken);
            var habitName = habits.FirstOrDefault(h => string.Equals(h.Id.ToString(), session.Event.HabitId, StringComparison.OrdinalIgnoreCase))?.Name;

            var payload = new SessionChange(
                EventId: session.Event.Id,
                OccurrenceUtc: session.IsSeriesDay ? session.Start : null,
                Title: session.Event.Title,
                HabitName: habitName,
                FromStartUtc: session.Start,
                FromEndUtc: session.End,
                ToStartUtc: newStart,
                Conflicts: conflicts);

            var proposal = new AssistantProposal
            {
                UserId = context.UserId,
                ConversationId = context.ConversationId,
                ToolCallId = context.ToolCallId,
                Kind = action == MoveAction ? AssistantProposalKind.Move : AssistantProposalKind.Delete,
                PayloadJson = payload.ToJson(),
                CreatedAt = context.NowUtc,
            };
            await _repository.AddProposalAsync(proposal);

            return ToolResult.Ok(new
            {
                proposalId = proposal.Id,
                action,
                title = payload.Title,
                from = new { start = ToolJson.Local(payload.FromStartUtc, context.LocalOffset), end = ToolJson.Local(payload.FromEndUtc, context.LocalOffset) },
                to = newStart is { } s && payload.ToEndUtc is { } e
                    ? new { start = ToolJson.Local(s, context.LocalOffset), end = ToolJson.Local(e, context.LocalOffset) }
                    : null,
                repeating = session.IsSeriesDay || session.Event.ParentEventId != null ? true : (bool?)null,
                clashes = conflicts.Count == 0 ? null : conflicts.Take(MaxConflictsListed).Select(c => new { date = c.Date, with = c.Title }),
                note = action == MoveAction
                    ? "Nothing is changed yet. The app shows a card with a move button; tell the user to tap it, without " +
                      "quoting its label. Only this one session moves, not the rest of its series. Never say it has been moved."
                    : "Nothing is deleted yet. The app shows a card with a delete button; tell the user to tap it, without " +
                      "quoting its label, and that a delete cannot be undone from the card. Only this one session goes, " +
                      "not the rest of its series. Never say it has been deleted.",
            });
        }

        private static DateTime Earliest(DateTime a, DateTime? b) => b is { } v && v < a ? v : a;

        private static DateTime Latest(DateTime a, DateTime? b) => b is { } v && v > a ? v : a;

        private static string Date(DateTime utc, TimeSpan offset) =>
            (RecurrenceExceptions.ToUtc(utc) + offset).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    }
}
