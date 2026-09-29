using MediatR;

namespace HabitTracker.Application.Features.Squads.Events
{
    /// <summary>
    /// <paramref name="UserIds"/> are no longer in the squad — they left, were removed, or the squad
    /// was deleted. The Web layer takes them out of its live chat and tells their apps to reload the
    /// squad's calendar, which they no longer see.
    /// </summary>
    public sealed record SquadMembersRemovedEvent(Guid SquadId, IReadOnlyList<string> UserIds) : INotification;
}
