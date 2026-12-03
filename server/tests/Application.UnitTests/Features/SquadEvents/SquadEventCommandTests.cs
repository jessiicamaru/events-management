using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.SquadEvents;
using HabitTracker.Application.Features.SquadEvents.Commands;
using HabitTracker.Application.Features.SquadEvents.Queries;
using HabitTracker.Domain.Entities;
using Xunit;
using static HabitTracker.Application.Tests.Features.SquadEvents.SquadCalendarFixture;

namespace HabitTracker.Application.Tests.Features.SquadEvents
{
    public class SquadEventCommandTests
    {
        private readonly SquadCalendarFixture _f = new();

        private static readonly DateOnly Monday = new(2026, 9, 28);

        private CreateSquadEventCommand Create(string caller = Leader, Action<CreateSquadEventCommand>? change = null)
        {
            var command = new CreateSquadEventCommand
            {
                CallerUserId = caller,
                SquadId = _f.Squad.Id,
                Title = "  Chạy bộ nhóm ",
                StartTime = Utc(2026, 9, 29, 6, 0),
                EndTime = Utc(2026, 9, 29, 6, 45),
                RecurrenceRule = "RRULE:FREQ=WEEKLY;BYDAY=TU,TH",
                ReminderMinutesBefore = new List<int> { 15 },
            };
            change?.Invoke(command);
            return command;
        }

        private UpdateSquadEventCommand UpdateOf(SquadEvent e, string caller, DateTime start, DateTime end, string? rule) => new()
        {
            CallerUserId = caller,
            EventId = e.Id,
            Title = e.Title,
            StartTime = start,
            EndTime = end,
            RecurrenceRule = rule,
        };

        // ── Create ───────────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Create_ShouldPutTheEventOnTheSquadsCalendar_AndTellTheMembers()
        {
            var result = await _f.Handlers.Handle(Create(), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Done);
            var saved = _f.Events.Items.Single();
            saved.Id.Should().Be(result.Id!.Value);
            saved.SquadId.Should().Be(_f.Squad.Id);
            saved.CreatedByUserId.Should().Be(Leader, "the caller from the token");
            saved.Title.Should().Be("Chạy bộ nhóm");
            saved.ReminderMinutesBefore.Should().Equal(15);
            _f.Published.Select(p => p.SquadId).Should().Equal(_f.Squad.Id);
        }

        [Fact]
        public async Task Create_ShouldBeForTheLeaderOnly_NotAnyMember()
        {
            var result = await _f.Handlers.Handle(Create(Member), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Forbidden);
            _f.Events.Items.Should().BeEmpty();
            _f.Published.Should().BeEmpty();
        }

        [Theory]
        [InlineData(Pending)]
        [InlineData(Stranger)]
        public async Task Create_ShouldRefuseSomeoneWhoIsNotAnApprovedMember(string caller)
        {
            var result = await _f.Handlers.Handle(Create(caller), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.NotFound);
            _f.Events.Items.Should().BeEmpty();
            _f.Published.Should().BeEmpty();
        }

        public static IEnumerable<object[]> BadFields() => new[]
        {
            new object[] { (Action<CreateSquadEventCommand>)(c => c.Title = "   "), "title" },
            new object[] { (Action<CreateSquadEventCommand>)(c => c.EndTime = c.StartTime), "end" },
            new object[] { (Action<CreateSquadEventCommand>)(c => c.EndTime = c.StartTime.AddHours(25)), "at most a day" },
            new object[] { (Action<CreateSquadEventCommand>)(c => c.RecurrenceRule = "RRULE:FREQ=HOURLY"), "Repeat" },
            new object[] { (Action<CreateSquadEventCommand>)(c => c.RecurrenceRule = "RRULE:FREQ=DAILY;COUNT=3"), "Repeat" },
        };

        [Theory]
        [MemberData(nameof(BadFields))]
        public async Task Create_ShouldRefuseFieldsItCannotSave_SayingWhy(Action<CreateSquadEventCommand> change, string reason)
        {
            var result = await _f.Handlers.Handle(Create(change: change), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Invalid);
            result.Error.Should().Contain(reason);
            _f.Events.Items.Should().BeEmpty();
        }

        [Fact]
        public async Task Create_ShouldTakeOnlyOneOfTheSquadsOwnCategories()
        {
            var own = new EventCategory { SquadId = _f.Squad.Id, Name = "Thể thao" };
            var personal = new EventCategory { UserId = Member, Name = "Riêng" };
            var otherSquads = new EventCategory { SquadId = _f.OtherSquad.Id, Name = "Sách" };
            _f.Categories.AddRange(new[] { own, personal, otherSquads });

            (await _f.Handlers.Handle(Create(change: c => c.CategoryId = personal.Id), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.Invalid);
            (await _f.Handlers.Handle(Create(change: c => c.CategoryId = otherSquads.Id), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.Invalid);
            (await _f.Handlers.Handle(Create(change: c => c.CategoryId = own.Id), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.Done);
        }

        // ── Update and delete ────────────────────────────────────────────────────────────

        [Theory]
        [InlineData(Leader, SquadEventOutcome.Done)]
        [InlineData(Member, SquadEventOutcome.Forbidden)] // made the event, and still not theirs to change
        [InlineData(OtherMember, SquadEventOutcome.Forbidden)]
        [InlineData(Pending, SquadEventOutcome.NotFound)]
        [InlineData(Stranger, SquadEventOutcome.NotFound)]
        public async Task Update_ShouldBeForTheLeaderOnly(string caller, SquadEventOutcome expected)
        {
            var run = _f.DailyRun();

            var result = await _f.Handlers.Handle(
                UpdateOf(run, caller, Utc(2026, 9, 21, 7, 0), Utc(2026, 9, 21, 7, 45), run.RecurrenceRule), CancellationToken.None);

            result.Outcome.Should().Be(expected);
            run.StartTime.Should().Be(expected == SquadEventOutcome.Done ? Utc(2026, 9, 21, 7, 0) : Utc(2026, 9, 21, 6, 0));
        }

        [Fact]
        public async Task Update_ShouldKeepWhoDidWhichDay_WhenTheSeriesMovesToAnotherHour()
        {
            var run = _f.DailyRun();
            _f.CheckIn(run, Member, Monday);

            await _f.Handlers.Handle(
                UpdateOf(run, Leader, Utc(2026, 9, 21, 18, 0), Utc(2026, 9, 21, 18, 45), run.RecurrenceRule), CancellationToken.None);

            _f.Events.CheckIns.Single().OccurrenceDate.Should().Be(Monday);
        }

        [Fact]
        public async Task Update_ShouldTakeASingleSessionsCheckInsAlong_WhenItMovesToAnotherDay()
        {
            var meetup = _f.Meetup();
            _f.CheckIn(meetup, Member, new DateOnly(2026, 9, 30));

            await _f.Handlers.Handle(
                UpdateOf(meetup, Leader, Utc(2026, 10, 1, 19, 0), Utc(2026, 10, 1, 20, 0), null), CancellationToken.None);

            _f.Events.CheckIns.Single().OccurrenceDate.Should().Be(new DateOnly(2026, 10, 1));
        }

        [Fact]
        public async Task Update_ShouldDropSkippedDays_WhenTheRepeatRuleChanges()
        {
            var run = _f.DailyRun();
            SquadEventRules.SkipDay(run, SquadEventRules.SessionOn(run, Monday)!);

            await _f.Handlers.Handle(
                UpdateOf(run, Leader, run.StartTime, run.EndTime, "RRULE:FREQ=WEEKLY;BYDAY=MO"), CancellationToken.None);

            run.RecurrenceExceptionDates.Should().BeNull("the skipped days were days of the old rule");
        }

        [Fact]
        public async Task Delete_WithADay_ShouldTakeOnlyThatDayOffTheSeries()
        {
            var run = _f.DailyRun();

            var result = await _f.Handlers.Handle(new DeleteSquadEventCommand(Leader, run.Id, Monday), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Done);
            _f.Events.Items.Should().Contain(run);
            SquadEventRules.SessionOn(run, Monday).Should().BeNull();
            SquadEventRules.SessionOn(run, Monday.AddDays(1)).Should().NotBeNull();
        }

        [Fact]
        public async Task Delete_WithoutADay_ShouldRemoveTheEvent_AndIsRefusedToEveryoneButTheLeader()
        {
            var meetup = _f.Meetup();

            (await _f.Handlers.Handle(new DeleteSquadEventCommand(OtherMember, meetup.Id), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.Forbidden);
            (await _f.Handlers.Handle(new DeleteSquadEventCommand(Member, meetup.Id), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.Forbidden, "making it does not make it theirs");
            _f.Events.Items.Should().Contain(meetup);

            (await _f.Handlers.Handle(new DeleteSquadEventCommand(Leader, meetup.Id), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.Done);
            _f.Events.Items.Should().BeEmpty();
        }

        // ── Check-ins ────────────────────────────────────────────────────────────────────

        [Fact]
        public async Task CheckIn_ShouldGrantXp_ToTheMemberAndToTheSquadsTheyContributeTo()
        {
            var run = _f.DailyRun();

            var result = await _f.Handlers.Handle(new CheckInSquadEventCommand(OtherMember, run.Id, Monday), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Done);
            result.AwardedXp.Should().Be(XpRules.BaseXp);
            _f.Users[OtherMember].TotalXP.Should().Be(XpRules.BaseXp);
            _f.Squad.TotalSquadXP.Should().Be(XpRules.BaseXp);
            _f.Events.CheckIns.Single().Should().Match<SquadEventCheckIn>(c =>
                c.UserId == OtherMember && c.OccurrenceDate == Monday && c.AwardedXp == XpRules.BaseXp);
            _f.Published.Should().ContainSingle();
        }

        [Fact]
        public async Task CheckIn_ASecondTime_ShouldGrantNothingMore()
        {
            var run = _f.DailyRun();
            await _f.Handlers.Handle(new CheckInSquadEventCommand(OtherMember, run.Id, Monday), CancellationToken.None);

            var again = await _f.Handlers.Handle(new CheckInSquadEventCommand(OtherMember, run.Id, Monday), CancellationToken.None);

            again.Outcome.Should().Be(SquadEventOutcome.Done);
            again.AwardedXp.Should().Be(0);
            _f.Users[OtherMember].TotalXP.Should().Be(XpRules.BaseXp);
            _f.Events.CheckIns.Should().ContainSingle();
        }

        [Fact]
        public async Task CheckIn_ShouldRefuseADayStillToCome_AndADayWithoutASession()
        {
            var run = _f.DailyRun();
            var meetup = _f.Meetup();

            (await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, run.Id, Monday.AddDays(1)), CancellationToken.None))
                .Error.Should().Contain("not happened yet");
            (await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, meetup.Id, Monday), CancellationToken.None))
                .Error.Should().Contain("no session that day");
            _f.Events.CheckIns.Should().BeEmpty();
            _f.Users[Member].TotalXP.Should().Be(0);
        }

        [Fact]
        public async Task CheckIn_ShouldBeOpenForAWeek_AndNotReachBackPastIt()
        {
            // Every day since 21 September: a newcomer could otherwise claim XP for each of them.
            var run = _f.DailyRun();

            (await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, run.Id, Monday.AddDays(-6)), CancellationToken.None))
                .Outcome.Should().Be(SquadEventOutcome.Done, "the seventh day, counting the session's own");
            (await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, run.Id, Monday.AddDays(-7)), CancellationToken.None))
                .Error.Should().Contain($"for {SquadEventRules.CheckInDays} days after it");
            _f.Events.CheckIns.Should().ContainSingle();
        }

        [Fact]
        public async Task CheckIn_ShouldRefuseASessionFromBeforeTheMemberJoined()
        {
            var run = _f.DailyRun();
            _f.Members.Single(m => m.UserId == Member).JoinedAt = Utc(2026, 9, 27, 20, 0);

            (await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, run.Id, Monday.AddDays(-2)), CancellationToken.None))
                .Error.Should().Contain("before you joined");
            (await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, run.Id, Monday.AddDays(-1)), CancellationToken.None))
                .Outcome.Should().Be(SquadEventOutcome.Done, "the day they joined counts");
            _f.Users[Member].TotalXP.Should().Be(XpRules.BaseXp);
        }

        [Fact]
        public async Task Query_ShouldSayWhichSessionsTheCallerMayStillCheckInTo()
        {
            var run = _f.DailyRun();
            _f.Members.Single(m => m.UserId == Member).JoinedAt = Utc(2026, 9, 23, 9, 0);

            var sessions = await _f.Query.Handle(
                new GetSquadEventsQuery(Member, Utc(2026, 9, 21, 0, 0), Utc(2026, 9, 30, 0, 0)), CancellationToken.None);

            sessions.Where(s => s.CheckInOpen).Select(s => s.OccurrenceDate).Should().Equal(
                "2026-09-23", "2026-09-24", "2026-09-25", "2026-09-26", "2026-09-27", "2026-09-28");
        }

        [Theory]
        [InlineData(Pending)]
        [InlineData(Stranger)]
        public async Task CheckIn_ShouldRefuseSomeoneWhoIsNotAnApprovedMember(string caller)
        {
            var run = _f.DailyRun();

            (await _f.Handlers.Handle(new CheckInSquadEventCommand(caller, run.Id, Monday), CancellationToken.None)).Outcome
                .Should().Be(SquadEventOutcome.NotFound);
            _f.Events.CheckIns.Should().BeEmpty();
        }

        [Fact]
        public async Task UndoCheckIn_ShouldRefundExactlyWhatWasGranted()
        {
            var run = _f.DailyRun();
            _f.CheckIn(run, Member, Monday, xp: 7);
            _f.Users[Member].TotalXP = 50;

            var result = await _f.Handlers.Handle(new UndoSquadEventCheckInCommand(Member, run.Id, Monday), CancellationToken.None);

            result.AwardedXp.Should().Be(7);
            _f.Users[Member].TotalXP.Should().Be(43, "the stored grant, not today's rate");
            _f.Events.CheckIns.Should().BeEmpty();
        }

        [Fact]
        public async Task UndoCheckIn_ShouldTakeBackTheSquadsShareToo()
        {
            var run = _f.DailyRun();
            await _f.Handlers.Handle(new CheckInSquadEventCommand(Member, run.Id, Monday), CancellationToken.None);
            _f.Squad.TotalSquadXP.Should().Be(XpRules.BaseXp);

            await _f.Handlers.Handle(new UndoSquadEventCheckInCommand(Member, run.Id, Monday), CancellationToken.None);

            _f.Squad.TotalSquadXP.Should().Be(0);
            _f.Grants.Should().BeEmpty();
        }

        [Fact]
        public async Task UndoCheckIn_WithNothingToTakeBack_ShouldChangeNothing()
        {
            var run = _f.DailyRun();
            _f.Users[Member].TotalXP = 50;

            var result = await _f.Handlers.Handle(new UndoSquadEventCheckInCommand(Member, run.Id, Monday), CancellationToken.None);

            result.Outcome.Should().Be(SquadEventOutcome.Done);
            _f.Users[Member].TotalXP.Should().Be(50);
        }
    }
}
