using MediatR;

namespace HabitTracker.Application.Features.SquadEvents.Events
{
    /// <summary>
    /// A squad's calendar changed — an event added, edited or deleted, or a member checked in —
    /// so every member's app should reload it. Pushed over SignalR by the Web layer.
    /// </summary>
    public sealed record SquadCalendarUpdatedEvent(Guid SquadId) : INotification;
}
