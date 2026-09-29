using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using HabitTracker.Infrastructure.Data;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace HabitTracker.Infrastructure.Repositories
{
    public class SquadEventRepository : ISquadEventRepository
    {
        private readonly ApplicationDbContext _context;

        public SquadEventRepository(ApplicationDbContext context)
        {
            _context = context;
        }

        public Task<List<SquadEvent>> GetForSquadsAsync(IReadOnlyCollection<Guid> squadIds, DateTime fromUtc, DateTime toUtc) =>
            _context.SquadEvents
                .Where(e => squadIds.Contains(e.SquadId))
                .Where(e => (e.StartTime < toUtc && e.EndTime > fromUtc)
                            || (e.RecurrenceRule != null && e.StartTime < toUtc))
                .ToListAsync();

        public Task<SquadEvent?> GetByIdAsync(Guid id) =>
            _context.SquadEvents.FirstOrDefaultAsync(e => e.Id == id);

        public async Task AddAsync(SquadEvent squadEvent)
        {
            await _context.SquadEvents.AddAsync(squadEvent);
            await _context.SaveChangesAsync();
        }

        public async Task UpdateAsync(SquadEvent squadEvent)
        {
            _context.SquadEvents.Update(squadEvent);
            await _context.SaveChangesAsync();
        }

        public async Task DeleteAsync(SquadEvent squadEvent)
        {
            _context.SquadEvents.Remove(squadEvent);
            await _context.SaveChangesAsync();
        }

        public Task<List<SquadEventCheckIn>> GetCheckInsAsync(IReadOnlyCollection<Guid> eventIds, DateOnly from, DateOnly to) =>
            _context.SquadEventCheckIns
                .Where(c => eventIds.Contains(c.SquadEventId) && c.OccurrenceDate >= from && c.OccurrenceDate <= to)
                .ToListAsync();

        public Task<SquadEventCheckIn?> GetCheckInAsync(Guid eventId, string userId, DateOnly occurrenceDate) =>
            _context.SquadEventCheckIns.FirstOrDefaultAsync(c =>
                c.SquadEventId == eventId && c.UserId == userId && c.OccurrenceDate == occurrenceDate);

        public async Task<bool> TryAddCheckInAsync(SquadEventCheckIn checkIn)
        {
            await _context.SquadEventCheckIns.AddAsync(checkIn);
            try
            {
                // Inside a transaction EF saves behind a savepoint and rolls back to it on
                // failure, so the caller's transaction is still usable after this returns false.
                await _context.SaveChangesAsync();
                return true;
            }
            catch (DbUpdateException ex) when (ex.InnerException is PostgresException
            {
                SqlState: PostgresErrorCodes.UniqueViolation,
                ConstraintName: ApplicationDbContext.OneCheckInPerMemberDayIndex
            })
            {
                // Still tracked as Added: the next SaveChanges would try to insert it again.
                _context.Entry(checkIn).State = EntityState.Detached;
                return false;
            }
        }

        public async Task DeleteCheckInAsync(SquadEventCheckIn checkIn)
        {
            _context.SquadEventCheckIns.Remove(checkIn);
            await _context.SaveChangesAsync();
        }

        public async Task MoveCheckInsAsync(Guid eventId, DateOnly from, DateOnly to)
        {
            var moving = await _context.SquadEventCheckIns
                .Where(c => c.SquadEventId == eventId && c.OccurrenceDate == from)
                .ToListAsync();
            foreach (var checkIn in moving) checkIn.OccurrenceDate = to;
            await _context.SaveChangesAsync();
        }
    }
}
