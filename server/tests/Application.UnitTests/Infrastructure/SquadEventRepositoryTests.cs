using System;
using System.Linq;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Domain.Entities;
using HabitTracker.Infrastructure.Data;
using HabitTracker.Infrastructure.Repositories;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace HabitTracker.Application.Tests.Infrastructure
{
    /// <summary>
    /// The range and day queries. The one-check-in-per-member-per-day index is a Postgres unique
    /// index, which EF's InMemory provider does not enforce, so TryAddCheckInAsync's refusal is
    /// covered through the handler tests' fake instead.
    /// </summary>
    public class SquadEventRepositoryTests
    {
        private readonly ApplicationDbContext _context = new(
            new DbContextOptionsBuilder<ApplicationDbContext>()
                .UseInMemoryDatabase(Guid.NewGuid().ToString())
                .Options);

        private readonly SquadEventRepository _repository;
        private readonly Guid _squad = Guid.NewGuid();
        private readonly Guid _otherSquad = Guid.NewGuid();

        private static readonly DateTime From = new(2026, 9, 28, 0, 0, 0, DateTimeKind.Utc);
        private static readonly DateTime To = new(2026, 10, 5, 0, 0, 0, DateTimeKind.Utc);

        public SquadEventRepositoryTests()
        {
            _repository = new SquadEventRepository(_context);
        }

        private async Task<SquadEvent> Add(Guid squadId, DateTime start, string? rule = null, string title = "x")
        {
            var e = new SquadEvent { SquadId = squadId, CreatedByUserId = "u", Title = title, StartTime = start, EndTime = start.AddHours(1), RecurrenceRule = rule };
            await _repository.AddAsync(e);
            return e;
        }

        [Fact]
        public async Task GetForSquads_ShouldReturnWhatCanHaveASessionInTheRange_OfThoseSquadsOnly()
        {
            await Add(_squad, From.AddDays(2), title: "inside");
            await Add(_squad, From.AddDays(-30), "RRULE:FREQ=DAILY", title: "series from before");
            await Add(_squad, From.AddDays(-3), title: "single before");
            await Add(_squad, To.AddDays(1), "RRULE:FREQ=DAILY", title: "series after");
            await Add(_otherSquad, From.AddDays(2), title: "other squad");

            var found = await _repository.GetForSquadsAsync(new[] { _squad }, From, To);

            found.Select(e => e.Title).Should().BeEquivalentTo(new[] { "inside", "series from before" });
        }

        [Fact]
        public async Task GetCheckIns_ShouldReturnTheDaysInTheRange_OfThoseEvents()
        {
            var a = await Add(_squad, From);
            var b = await Add(_squad, From);
            foreach (var (eventId, day) in new[] { (a.Id, 27), (a.Id, 28), (a.Id, 30), (b.Id, 29) })
            {
                await _repository.TryAddCheckInAsync(new SquadEventCheckIn { SquadEventId = eventId, UserId = "u", OccurrenceDate = new DateOnly(2026, 9, day) });
            }

            var found = await _repository.GetCheckInsAsync(new[] { a.Id }, new DateOnly(2026, 9, 28), new DateOnly(2026, 9, 30));

            found.Select(c => c.OccurrenceDate.Day).Should().BeEquivalentTo(new[] { 28, 30 });
        }

        [Fact]
        public async Task MoveCheckIns_ShouldMoveOnlyThatEventsCheckInsOnThatDay()
        {
            var a = await Add(_squad, From);
            var b = await Add(_squad, From);
            var day = new DateOnly(2026, 9, 30);
            await _repository.TryAddCheckInAsync(new SquadEventCheckIn { SquadEventId = a.Id, UserId = "u1", OccurrenceDate = day });
            await _repository.TryAddCheckInAsync(new SquadEventCheckIn { SquadEventId = a.Id, UserId = "u2", OccurrenceDate = day });
            await _repository.TryAddCheckInAsync(new SquadEventCheckIn { SquadEventId = b.Id, UserId = "u1", OccurrenceDate = day });

            await _repository.MoveCheckInsAsync(a.Id, day, day.AddDays(1));

            _context.SquadEventCheckIns.Where(c => c.SquadEventId == a.Id).Select(c => c.OccurrenceDate)
                .Should().OnlyContain(d => d == day.AddDays(1));
            _context.SquadEventCheckIns.Single(c => c.SquadEventId == b.Id).OccurrenceDate.Should().Be(day);
        }
    }
}
