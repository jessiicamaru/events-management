using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Features.SquadEvents.Commands;
using HabitTracker.Application.Features.SquadEvents.Queries;
using HabitTracker.Domain.Entities;
using Xunit;
using static HabitTracker.Application.Tests.Features.SquadEvents.SquadCalendarFixture;

namespace HabitTracker.Application.Tests.Features.SquadEvents
{
    /// <summary>
    /// A squad event's tasks: the leader lists them, each member ticks their own at each
    /// session, and a tick is only that — no XP, and the session is not marked done by it.
    /// </summary>
    public class SquadEventTaskTests
    {
        private readonly SquadCalendarFixture _f = new();

        private static readonly DateOnly Monday = new(2026, 9, 28);

        private Task<SquadEventResult> Tick(string caller, SquadEvent e, SquadEventTask task, DateOnly day, bool done = true) =>
            _f.Handlers.Handle(new SetSquadEventTaskCheckCommand(caller, e.Id, task.Id, day, done), CancellationToken.None);

        private UpdateSquadEventCommand Update(SquadEvent e, List<SquadEventTaskInput>? tasks, DateTime? start = null) => new()
        {
            CallerUserId = Leader,
            EventId = e.Id,
            Title = e.Title,
            StartTime = start ?? e.StartTime,
            EndTime = (start ?? e.StartTime) + (e.EndTime - e.StartTime),
            RecurrenceRule = e.RecurrenceRule,
            Tasks = tasks,
        };

        // ── Listing them ─────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Create_ShouldSaveTheTasks_InTheOrderGiven()
        {
            var result = await _f.Handlers.Handle(new CreateSquadEventCommand
            {
                CallerUserId = Leader,
                SquadId = _f.Squad.Id,
                Title = "Chạy bộ nhóm",
                StartTime = Utc(2026, 9, 29, 6, 0),
                EndTime = Utc(2026, 9, 29, 6, 45),
                Tasks = new() { new(null, " Khởi động "), new(null, "Chạy 5km"), new(null, "Giãn cơ") },
            }, CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Done);
            _f.Events.Tasks.OrderBy(t => t.Order).Select(t => t.Title).Should().Equal("Khởi động", "Chạy 5km", "Giãn cơ");
            _f.Events.Tasks.Should().OnlyContain(t => t.SquadEventId == result.Id);
        }

        [Fact]
        public async Task Update_ShouldKeepWhoTickedATaskItKeeps_AndDropTheTicksOfOnesItRemoves()
        {
            var run = _f.DailyRun();
            var (warmUp, stretch) = (_f.AddTasks(run, "Khởi động", "Giãn cơ") is var t ? (t[0], t[1]) : default);
            _f.Tick(warmUp, Member, Monday);
            _f.Tick(stretch, Member, Monday);

            await _f.Handlers.Handle(Update(run, new() { new(warmUp.Id, "Khởi động kỹ"), new(null, "Uống nước") }), CancellationToken.None);

            _f.Events.Tasks.OrderBy(t => t.Order).Select(t => t.Title).Should().Equal("Khởi động kỹ", "Uống nước");
            _f.Events.TaskChecks.Should().ContainSingle().Which.SquadEventTaskId.Should().Be(warmUp.Id, "renamed, still the same task");
        }

        [Fact]
        public async Task Update_WithoutTasks_ShouldLeaveThemAlone()
        {
            var run = _f.DailyRun();
            _f.AddTasks(run, "Khởi động");

            await _f.Handlers.Handle(Update(run, tasks: null), CancellationToken.None);

            _f.Events.Tasks.Should().ContainSingle();
        }

        [Fact]
        public async Task Update_ShouldTakeASingleSessionsTicksAlong_WhenItMovesToAnotherDay()
        {
            var meetup = _f.Meetup();
            var task = _f.AddTasks(meetup, "Mang bóng").Single();
            _f.Tick(task, Member, new DateOnly(2026, 9, 30));

            await _f.Handlers.Handle(Update(meetup, tasks: null, start: Utc(2026, 10, 1, 19, 0)), CancellationToken.None);

            _f.Events.TaskChecks.Single().OccurrenceDate.Should().Be(new DateOnly(2026, 10, 1));
        }

        [Theory]
        [InlineData(21, "Chạy", "at most 20 tasks")]
        [InlineData(1, "   ", "Every task needs a title")]
        public async Task Create_ShouldRefuseTasksItCannotSave(int count, string title, string reason)
        {
            var result = await _f.Handlers.Handle(new CreateSquadEventCommand
            {
                CallerUserId = Leader,
                SquadId = _f.Squad.Id,
                Title = "Chạy bộ nhóm",
                StartTime = Utc(2026, 9, 29, 6, 0),
                EndTime = Utc(2026, 9, 29, 6, 45),
                Tasks = Enumerable.Range(0, count).Select(_ => new SquadEventTaskInput(null, title)).ToList(),
            }, CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Invalid);
            result.Error.Should().Contain(reason);
            _f.Events.Items.Should().BeEmpty();
        }

        [Fact]
        public async Task Create_ShouldKeepEveryFieldAPersonalTaskHas()
        {
            await _f.Handlers.Handle(new CreateSquadEventCommand
            {
                CallerUserId = Leader,
                SquadId = _f.Squad.Id,
                Title = "Chạy bộ nhóm",
                StartTime = Utc(2026, 9, 29, 6, 0),
                EndTime = Utc(2026, 9, 29, 6, 45),
                Tasks = new() { new(null, "Chạy 5km", " Giữ nhịp đều ", Priority.High, 30), new(null, "Giãn cơ", "  ") },
            }, CancellationToken.None);

            var tasks = _f.Events.Tasks.OrderBy(t => t.Order).ToList();
            (tasks[0].Description, tasks[0].Priority, tasks[0].EstimatedMinutes).Should().Be(("Giữ nhịp đều", Priority.High, 30));
            (tasks[1].Description, tasks[1].Priority, tasks[1].EstimatedMinutes).Should().Be(((string?)null, Priority.Medium, (int?)null),
                "a blank description is none, and the rest default as a personal task's do");
        }

        [Theory]
        [InlineData(0, Priority.Medium, 1, "between 1 and 1440 minutes")]
        [InlineData(1441, Priority.Medium, 1, "between 1 and 1440 minutes")]
        [InlineData(null, (Priority)7, 1, "low, medium or high")]
        [InlineData(null, Priority.Medium, 1001, "at most 1000 characters")]
        public async Task Create_ShouldRefuseATaskWhoseDetailsItCannotSave(int? minutes, Priority priority, int descriptionLength, string reason)
        {
            var result = await _f.Handlers.Handle(new CreateSquadEventCommand
            {
                CallerUserId = Leader,
                SquadId = _f.Squad.Id,
                Title = "Chạy bộ nhóm",
                StartTime = Utc(2026, 9, 29, 6, 0),
                EndTime = Utc(2026, 9, 29, 6, 45),
                Tasks = new() { new(null, "Chạy", new string('x', descriptionLength), priority, minutes) },
            }, CancellationToken.None);

            result.Error.Should().Contain(reason);
            _f.Events.Items.Should().BeEmpty();
        }

        // ── Ticking them ─────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Tick_ShouldBeTheMembersOwn_AndGrantNothing()
        {
            var run = _f.DailyRun();
            var task = _f.AddTasks(run, "Khởi động").Single();

            (await Tick(OtherMember, run, task, Monday)).Outcome.Should().Be(SquadEventOutcome.Done);

            _f.Events.TaskChecks.Should().ContainSingle().Which.Should().Match<SquadEventTaskCheck>(c =>
                c.UserId == OtherMember && c.OccurrenceDate == Monday);
            _f.Users[OtherMember].TotalXP.Should().Be(0, "a task is not the session: no XP");
            _f.Events.CheckIns.Should().BeEmpty("ticking a task does not mark the session done");
            _f.Published.Should().ContainSingle();
        }

        [Fact]
        public async Task Tick_Twice_ShouldKeepOneTick_AndUntickShouldTakeItBack()
        {
            var run = _f.DailyRun();
            var task = _f.AddTasks(run, "Khởi động").Single();

            await Tick(Member, run, task, Monday);
            await Tick(Member, run, task, Monday);
            _f.Events.TaskChecks.Should().ContainSingle();

            await Tick(Member, run, task, Monday, done: false);
            _f.Events.TaskChecks.Should().BeEmpty();
        }

        [Fact]
        public async Task Tick_ShouldRefuseATaskOfAnotherEvent()
        {
            var run = _f.DailyRun();
            var meetup = _f.Meetup();
            var othersTask = _f.AddTasks(meetup, "Mang bóng").Single();

            (await Tick(Member, run, othersTask, Monday)).Outcome.Should().Be(SquadEventOutcome.NotFound);
            _f.Events.TaskChecks.Should().BeEmpty();
        }

        [Fact]
        public async Task Tick_ShouldBeOpenForASessionStillToCome_AsAPersonalEventsTasksAre()
        {
            var run = _f.DailyRun();
            var task = _f.AddTasks(run, "Chuẩn bị giày").Single();

            (await Tick(Member, run, task, Monday.AddDays(3))).Outcome.Should().Be(SquadEventOutcome.Done);

            _f.Events.TaskChecks.Should().ContainSingle().Which.OccurrenceDate.Should().Be(Monday.AddDays(3));
            _f.Users[Member].TotalXP.Should().Be(0);
        }

        [Fact]
        public async Task Tick_ShouldRefuseADayWithoutASession_AndSomeoneOutsideTheSquad()
        {
            var meetup = _f.Meetup();
            var task = _f.AddTasks(meetup, "Mang bóng").Single();

            (await Tick(Member, meetup, task, new DateOnly(2026, 10, 1))).Error.Should().Contain("no session that day");
            (await Tick(Stranger, meetup, task, new DateOnly(2026, 9, 30))).Outcome.Should().Be(SquadEventOutcome.NotFound);
            (await Tick(Pending, meetup, task, new DateOnly(2026, 9, 30))).Outcome.Should().Be(SquadEventOutcome.NotFound);
            _f.Events.TaskChecks.Should().BeEmpty();
        }

        [Fact]
        public async Task Tick_ShouldRefuseSomeoneOutsideTheSquad()
        {
            var run = _f.DailyRun();
            var task = _f.AddTasks(run, "Khởi động").Single();

            (await Tick(Stranger, run, task, Monday)).Outcome.Should().Be(SquadEventOutcome.NotFound);
            (await Tick(Pending, run, task, Monday)).Outcome.Should().Be(SquadEventOutcome.NotFound);
            _f.Events.TaskChecks.Should().BeEmpty();
        }

        // ── Reading them ─────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Query_ShouldGiveEachSessionItsTasks_WithWhoTickedThemThatDay()
        {
            var run = _f.DailyRun();
            var tasks = _f.AddTasks(run, "Khởi động", "Giãn cơ");
            (tasks[0].Description, tasks[0].Priority, tasks[0].EstimatedMinutes) = ("Xoay khớp", Priority.Low, 10);
            _f.Tick(tasks[0], Member, Monday);
            _f.Tick(tasks[0], "someone-who-left", Monday);
            _f.Tick(tasks[1], OtherMember, Monday.AddDays(-1));

            var sessions = await _f.Query.Handle(
                new GetSquadEventsQuery(Member, Utc(2026, 9, 28, 0, 0), Utc(2026, 9, 29, 0, 0)), CancellationToken.None);

            var monday = sessions.Single().Tasks;
            monday.Select(t => t.Title).Should().Equal("Khởi động", "Giãn cơ");
            (monday[0].Description, monday[0].Priority, monday[0].EstimatedMinutes).Should().Be(("Xoay khớp", Priority.Low, 10));
            monday[0].Done.Should().BeTrue();
            monday[0].DoneBy.Select(d => d.Name).Should().Equal(new[] { "Minh" }, "former members are not listed");
            monday[1].Done.Should().BeFalse();
            monday[1].DoneBy.Should().BeEmpty("Sunday's tick is Sunday's");
        }
    }
}
