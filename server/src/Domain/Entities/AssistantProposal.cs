namespace HabitTracker.Domain.Entities
{
    /// <summary>
    /// A change the assistant suggested to the calendar — a new repeating session, or moving or
    /// deleting one session — waiting for the user.
    /// </summary>
    /// <remarks>
    /// The assistant never writes to the calendar itself: a tool records a proposal, the app
    /// shows it as a card with a button, and only that tap makes the change. The proposal keeps
    /// what the change touched, so the same card can undo it (except a delete).
    /// </remarks>
    public class AssistantProposal
    {
        public Guid Id { get; set; } = Guid.NewGuid();
        public string UserId { get; set; } = string.Empty;
        public Guid ConversationId { get; set; }
        public AssistantConversation? Conversation { get; set; }

        /// <summary>The tool call that made it — ties the card to its place in the conversation.</summary>
        public string ToolCallId { get; set; } = string.Empty;

        /// <summary><see cref="AssistantProposalKind"/>: what applying it does, and so the shape of <see cref="PayloadJson"/>.</summary>
        public string Kind { get; set; } = AssistantProposalKind.Create;

        /// <summary>What applying it does, as JSON. Its shape belongs to the tool that wrote it.</summary>
        public string PayloadJson { get; set; } = "{}";

        /// <summary><see cref="AssistantProposalStatus"/>.</summary>
        public string Status { get; set; } = AssistantProposalStatus.Pending;

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? ResolvedAt { get; set; }

        /// <summary>The repeating event applying it created, for undo.</summary>
        public Guid? CreatedEventId { get; set; }

        /// <summary>The habit applying it created, if it made a new one, for undo.</summary>
        public Guid? CreatedHabitId { get; set; }

        /// <summary>
        /// For a move: the event that now holds the session at its new time — the one-off event
        /// itself, or the day split off from its series — for undo.
        /// </summary>
        public Guid? ChangedEventId { get; set; }
    }

    public static class AssistantProposalKind
    {
        /// <summary>A new repeating session, from <c>propose_schedule</c>.</summary>
        public const string Create = "create";

        /// <summary>One session to another time, from <c>propose_change</c>.</summary>
        public const string Move = "move";

        /// <summary>One session off the calendar, from <c>propose_change</c>. Not undoable.</summary>
        public const string Delete = "delete";
    }

    public static class AssistantProposalStatus
    {
        public const string Pending = "pending";
        public const string Applied = "applied";
        public const string Dismissed = "dismissed";
        public const string Undone = "undone";
    }
}
