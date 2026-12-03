using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using HabitTracker.Domain.Entities;

namespace HabitTracker.Domain.Interfaces
{
    public interface ISquadEventRepository
    {
        /// <summary>
        /// The events of <paramref name="squadIds"/> that can have a session in
        /// [<paramref name="fromUtc"/>, <paramref name="toUtc"/>): single ones that overlap it,
        /// and every series that started before its end.
        /// </summary>
        Task<List<SquadEvent>> GetForSquadsAsync(IReadOnlyCollection<Guid> squadIds, DateTime fromUtc, DateTime toUtc);

        Task<SquadEvent?> GetByIdAsync(Guid id);
        Task AddAsync(SquadEvent squadEvent);
        Task UpdateAsync(SquadEvent squadEvent);

        /// <summary>Deletes the event and, with it, every check-in on it.</summary>
        Task DeleteAsync(SquadEvent squadEvent);

        /// <summary>Check-ins on <paramref name="eventIds"/> for days in [<paramref name="from"/>, <paramref name="to"/>].</summary>
        Task<List<SquadEventCheckIn>> GetCheckInsAsync(IReadOnlyCollection<Guid> eventIds, DateOnly from, DateOnly to);

        Task<SquadEventCheckIn?> GetCheckInAsync(Guid eventId, string userId, DateOnly occurrenceDate);

        /// <summary>
        /// Adds a check-in; false when this member already checked in on that day (a second
        /// tap, or two devices), instead of throwing.
        /// </summary>
        Task<bool> TryAddCheckInAsync(SquadEventCheckIn checkIn);

        Task DeleteCheckInAsync(SquadEventCheckIn checkIn);

        /// <summary>Moves every check-in of a single event from one day to another, when the event moves.</summary>
        Task MoveCheckInsAsync(Guid eventId, DateOnly from, DateOnly to);
    }
}
