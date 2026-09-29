using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.SquadEvents.Commands;
using HabitTracker.Application.Features.SquadEvents.Events;
using HabitTracker.Application.Features.SquadEvents.Queries;
using HabitTracker.Application.Tests.TestDoubles;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;
using Moq;

namespace HabitTracker.Application.Tests.Features.SquadEvents
{
    /// <summary>
    /// One squad — a leader, two members, one pending request — plus an outsider, and the
    /// repositories the squad calendar reads, in memory.
    /// </summary>
    public class SquadCalendarFixture
    {
        public const string Leader = "leader";
        public const string Member = "member";
        public const string OtherMember = "other";
        public const string Pending = "pending";
        public const string Stranger = "stranger";

        public static readonly TimeSpan Offset = StreakCalculator.DefaultDayBoundaryOffset;

        // 14:00 on Monday 28 September 2026, local.
        public static readonly DateTime Now = Utc(2026, 9, 28, 14, 0);

        public readonly Squad Squad = new() { Name = "Chạy sáng" };
        public readonly Squad OtherSquad = new() { Name = "Đọc sách" };
        public readonly List<SquadMember> Members = new();
        public readonly Dictionary<string, ApplicationUser> Users = new();
        public readonly InMemorySquadEventRepository Events = new();
        public readonly List<EventCategory> Categories = new();
        public readonly List<SquadCalendarUpdatedEvent> Published = new();
        public readonly List<SquadXpGrant> Grants = new();
        public readonly FixedTimeProvider Clock = new(Now);

        public readonly Mock<ISquadRepository> Squads = new();
        private readonly Mock<IEventCategoryRepository> _categories = new();
        private readonly Mock<IUserRepository> _users = new();
        private readonly Mock<IPublisher> _publisher = new();

        public SquadCalendarFixture()
        {
            AddMember(Squad, Leader, SquadMember.LeaderRole, email: "leader@x.io");
            AddMember(Squad, Member, SquadMember.MemberRole, nickname: "Minh");
            AddMember(Squad, OtherMember, SquadMember.MemberRole, email: "lan@x.io");
            AddMember(Squad, Pending, SquadMember.MemberRole, approved: false);
            AddMember(OtherSquad, Stranger, SquadMember.LeaderRole);

            Squads.Setup(r => r.GetMembershipAsync(It.IsAny<Guid>(), It.IsAny<string>()))
                .ReturnsAsync((Guid squadId, string userId) => Members.FirstOrDefault(m => m.SquadId == squadId && m.UserId == userId));
            Squads.Setup(r => r.GetSquadMembersAsync(It.IsAny<Guid>()))
                .ReturnsAsync((Guid squadId) => Members.Where(m => m.SquadId == squadId).ToList());
            Squads.Setup(r => r.GetSquadsByUserIdAsync(It.IsAny<string>()))
                .ReturnsAsync((string userId) => Members.Where(m => m.UserId == userId && m.IsApproved).Select(m => m.Squad!).ToList());
            Squads.Setup(r => r.GetSquadByIdAsync(It.IsAny<Guid>()))
                .ReturnsAsync((Guid id) => new[] { Squad, OtherSquad }.FirstOrDefault(s => s.Id == id));
            Squads.Setup(r => r.AddXpGrantAsync(It.IsAny<SquadXpGrant>()))
                .Callback<SquadXpGrant>(Grants.Add).Returns(Task.CompletedTask);
            Squads.Setup(r => r.GetXpGrantsAsync(It.IsAny<string>(), It.IsAny<string>()))
                .ReturnsAsync((string userId, string source) => Grants.Where(g => g.UserId == userId && g.Source == source).ToList());
            Squads.Setup(r => r.RemoveXpGrantsAsync(It.IsAny<IEnumerable<SquadXpGrant>>()))
                .Callback<IEnumerable<SquadXpGrant>>(gone => Grants.RemoveAll(gone.Contains)).Returns(Task.CompletedTask);

            _categories.Setup(r => r.GetByIdAsync(It.IsAny<Guid>()))
                .ReturnsAsync((Guid id) => Categories.FirstOrDefault(c => c.Id == id));
            _users.Setup(r => r.GetByIdAsync(It.IsAny<string>()))
                .ReturnsAsync((string id) => Users.GetValueOrDefault(id));
            _publisher.Setup(p => p.Publish(It.IsAny<SquadCalendarUpdatedEvent>(), It.IsAny<CancellationToken>()))
                .Callback<SquadCalendarUpdatedEvent, CancellationToken>((e, _) => Published.Add(e))
                .Returns(Task.CompletedTask);
        }

        /// <summary>A local wall-clock time as UTC.</summary>
        public static DateTime Utc(int year, int month, int day, int hour, int minute) =>
            DateTime.SpecifyKind(new DateTime(year, month, day, hour, minute, 0) - Offset, DateTimeKind.Utc);

        public SquadMember AddMember(Squad squad, string userId, string role, bool approved = true,
            string? nickname = null, string? email = null)
        {
            Users[userId] = new ApplicationUser { Id = userId, Email = email ?? $"{userId}@x.io" };
            var member = new SquadMember
            {
                SquadId = squad.Id, Squad = squad, UserId = userId, User = Users[userId],
                Role = role, IsApproved = approved, Nickname = nickname,
                // Long before any session the tests use, unless a test says otherwise.
                JoinedAt = Utc(2026, 1, 1, 0, 0),
            };
            Members.Add(member);
            return member;
        }

        public SquadEventCommandHandlers Handlers => new(
            Events, Squads.Object, _categories.Object, _users.Object, new PassThroughUnitOfWork(), _publisher.Object, Clock);

        public GetSquadEventsQueryHandler Query => new(Events, Squads.Object, Clock);

        /// <summary>A run at 06:00–06:45 local every day from Monday 21 September, made by <see cref="Member"/>.</summary>
        public SquadEvent DailyRun()
        {
            var run = new SquadEvent
            {
                SquadId = Squad.Id,
                CreatedByUserId = Member,
                Title = "Chạy bộ nhóm",
                StartTime = Utc(2026, 9, 21, 6, 0),
                EndTime = Utc(2026, 9, 21, 6, 45),
                RecurrenceRule = "RRULE:FREQ=DAILY",
            };
            Events.Items.Add(run);
            return run;
        }

        /// <summary>A single session on Wednesday 30 September, 19:00–20:00 local, made by <see cref="Member"/>.</summary>
        public SquadEvent Meetup()
        {
            var meetup = new SquadEvent
            {
                SquadId = Squad.Id,
                CreatedByUserId = Member,
                Title = "Gặp mặt",
                StartTime = Utc(2026, 9, 30, 19, 0),
                EndTime = Utc(2026, 9, 30, 20, 0),
            };
            Events.Items.Add(meetup);
            return meetup;
        }

        /// <summary>Gives <paramref name="squadEvent"/> tasks with these titles, in order.</summary>
        public List<SquadEventTask> AddTasks(SquadEvent squadEvent, params string[] titles)
        {
            var tasks = titles.Select((title, order) => new SquadEventTask { SquadEventId = squadEvent.Id, Title = title, Order = order }).ToList();
            Events.Tasks.AddRange(tasks);
            return tasks;
        }

        public void Tick(SquadEventTask task, string userId, DateOnly day) =>
            Events.TaskChecks.Add(new SquadEventTaskCheck { SquadEventTaskId = task.Id, UserId = userId, OccurrenceDate = day });

        public void CheckIn(SquadEvent squadEvent, string userId, DateOnly day, int xp = XpRules.BaseXp) =>
            Events.CheckIns.Add(new SquadEventCheckIn { SquadEventId = squadEvent.Id, UserId = userId, OccurrenceDate = day, AwardedXp = xp });
    }

    /// <summary>The squad calendar's repository in memory, with its one-check-in-per-member-per-day rule.</summary>
    public class InMemorySquadEventRepository : ISquadEventRepository
    {
        public List<SquadEvent> Items { get; } = new();
        public List<SquadEventCheckIn> CheckIns { get; } = new();
        public List<SquadEventTask> Tasks { get; } = new();
        public List<SquadEventTaskCheck> TaskChecks { get; } = new();

        public Task<List<SquadEvent>> GetForSquadsAsync(IReadOnlyCollection<Guid> squadIds, DateTime fromUtc, DateTime toUtc) =>
            Task.FromResult(Items.Where(e => squadIds.Contains(e.SquadId)
                && ((e.StartTime < toUtc && e.EndTime > fromUtc) || (e.RecurrenceRule != null && e.StartTime < toUtc))).ToList());

        public Task<SquadEvent?> GetByIdAsync(Guid id) => Task.FromResult(Items.FirstOrDefault(e => e.Id == id));

        public Task AddAsync(SquadEvent squadEvent)
        {
            Items.Add(squadEvent);
            return Task.CompletedTask;
        }

        public Task UpdateAsync(SquadEvent squadEvent) => Task.CompletedTask;

        public Task DeleteAsync(SquadEvent squadEvent)
        {
            Items.Remove(squadEvent);
            CheckIns.RemoveAll(c => c.SquadEventId == squadEvent.Id);
            var taskIds = Tasks.Where(t => t.SquadEventId == squadEvent.Id).Select(t => t.Id).ToHashSet();
            TaskChecks.RemoveAll(c => taskIds.Contains(c.SquadEventTaskId));
            Tasks.RemoveAll(t => taskIds.Contains(t.Id));
            return Task.CompletedTask;
        }

        public Task<List<SquadEventCheckIn>> GetCheckInsAsync(IReadOnlyCollection<Guid> eventIds, DateOnly from, DateOnly to) =>
            Task.FromResult(CheckIns.Where(c => eventIds.Contains(c.SquadEventId) && c.OccurrenceDate >= from && c.OccurrenceDate <= to).ToList());

        public Task<SquadEventCheckIn?> GetCheckInAsync(Guid eventId, string userId, DateOnly occurrenceDate) =>
            Task.FromResult(CheckIns.FirstOrDefault(c => c.SquadEventId == eventId && c.UserId == userId && c.OccurrenceDate == occurrenceDate));

        public Task<bool> TryAddCheckInAsync(SquadEventCheckIn checkIn)
        {
            if (CheckIns.Any(c => c.SquadEventId == checkIn.SquadEventId && c.UserId == checkIn.UserId && c.OccurrenceDate == checkIn.OccurrenceDate))
            {
                return Task.FromResult(false);
            }
            CheckIns.Add(checkIn);
            return Task.FromResult(true);
        }

        public Task DeleteCheckInAsync(SquadEventCheckIn checkIn)
        {
            CheckIns.Remove(checkIn);
            return Task.CompletedTask;
        }

        public Task MoveCheckInsAsync(Guid eventId, DateOnly from, DateOnly to)
        {
            foreach (var c in CheckIns.Where(c => c.SquadEventId == eventId && c.OccurrenceDate == from)) c.OccurrenceDate = to;
            return Task.CompletedTask;
        }

        public Task<List<SquadEventTask>> GetTasksAsync(IReadOnlyCollection<Guid> eventIds) =>
            Task.FromResult(Tasks.Where(t => eventIds.Contains(t.SquadEventId)).OrderBy(t => t.Order).ToList());

        public Task ReplaceTasksAsync(Guid eventId, IReadOnlyList<SquadEventTaskFields> tasks)
        {
            var existing = Tasks.Where(t => t.SquadEventId == eventId).ToList();
            var kept = new HashSet<Guid>();
            for (var order = 0; order < tasks.Count; order++)
            {
                var task = tasks[order].Id is { } taskId ? existing.FirstOrDefault(t => t.Id == taskId) : null;
                if (task == null)
                {
                    task = new SquadEventTask { SquadEventId = eventId };
                    Tasks.Add(task);
                }
                else
                {
                    kept.Add(task.Id);
                }
                task.Apply(tasks[order], order);
            }
            foreach (var gone in existing.Where(t => !kept.Contains(t.Id)))
            {
                Tasks.Remove(gone);
                TaskChecks.RemoveAll(c => c.SquadEventTaskId == gone.Id);
            }
            return Task.CompletedTask;
        }

        public Task<List<SquadEventTaskCheck>> GetTaskChecksAsync(IReadOnlyCollection<Guid> taskIds, DateOnly from, DateOnly to) =>
            Task.FromResult(TaskChecks.Where(c => taskIds.Contains(c.SquadEventTaskId) && c.OccurrenceDate >= from && c.OccurrenceDate <= to).ToList());

        public Task<SquadEventTaskCheck?> GetTaskCheckAsync(Guid taskId, string userId, DateOnly occurrenceDate) =>
            Task.FromResult(TaskChecks.FirstOrDefault(c => c.SquadEventTaskId == taskId && c.UserId == userId && c.OccurrenceDate == occurrenceDate));

        public Task<bool> TryAddTaskCheckAsync(SquadEventTaskCheck check)
        {
            if (TaskChecks.Any(c => c.SquadEventTaskId == check.SquadEventTaskId && c.UserId == check.UserId && c.OccurrenceDate == check.OccurrenceDate))
            {
                return Task.FromResult(false);
            }
            TaskChecks.Add(check);
            return Task.FromResult(true);
        }

        public Task DeleteTaskCheckAsync(SquadEventTaskCheck check)
        {
            TaskChecks.Remove(check);
            return Task.CompletedTask;
        }

        public Task MoveTaskChecksAsync(Guid eventId, DateOnly from, DateOnly to)
        {
            var taskIds = Tasks.Where(t => t.SquadEventId == eventId).Select(t => t.Id).ToHashSet();
            foreach (var c in TaskChecks.Where(c => taskIds.Contains(c.SquadEventTaskId) && c.OccurrenceDate == from)) c.OccurrenceDate = to;
            return Task.CompletedTask;
        }
    }
}
