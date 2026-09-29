using MediatR;

namespace HabitTracker.Application.Features.Squads.Events
{
    /// <summary>
    /// Something about a squad changed that its members see — who is in it or waiting to be, who
    /// leads it, its settings, a nickname — so every app showing it should reload it. Pushed over
    /// SignalR by the Web layer to everyone with a row in the squad, pending requests included, so a
    /// request that is approved shows up for the person who made it.
    /// </summary>
    public sealed record SquadChangedEvent(Guid SquadId) : INotification;
}
