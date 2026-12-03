using System;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Features.SquadEvents;
using HabitTracker.Application.Features.SquadEvents.Queries;
using HabitTracker.Domain.Entities;
using Xunit;
using static HabitTracker.Application.Tests.Features.SquadEvents.SquadCalendarFixture;

namespace HabitTracker.Application.Tests.Features.SquadEvents
{
    /// <summary>Who sees a squad's calendar, and what each session says about who has done it.</summary>
    public class SquadEventQueryTests
    {
        private readonly SquadCalendarFixture _f = new();

        // Monday 28 September to Monday 5 October, local.
        private static readonly DateTime From = Utc(2026, 9, 28, 0, 0);
        private static readonly DateTime To = Utc(2026, 10, 5, 0, 0);

        private Task<System.Collections.Generic.IReadOnlyList<SquadEventSessionDto>> Read(string userId, Guid? squadId = null) =>
            _f.Query.Handle(new GetSquadEventsQuery(userId, From, To, squadId), CancellationToken.None);

        [Fact]
        public async Task ShouldShowEveryMemberTheSquadsCalendar_WithTheSeriesExpandedIntoDays()
        {
            _f.DailyRun();
            _f.Meetup();

            var sessions = await Read(OtherMember);

            sessions.Where(s => s.Title == "Chạy bộ nhóm").Select(s => s.OccurrenceDate).Should().Equal(
                "2026-09-28", "2026-09-29", "2026-09-30", "2026-10-01", "2026-10-02", "2026-10-03", "2026-10-04");
            sessions.Should().ContainSingle(s => s.Title == "Gặp mặt");
            sessions.Should().OnlyContain(s => s.SquadName == "Chạy sáng", "the app badges each session with its squad");
        }

        [Fact]
        public async Task ShouldShowSomeoneWhoJoinsLater_TheEventsMadeBeforeTheyJoined()
        {
            _f.DailyRun();
            _f.AddMember(_f.Squad, "newcomer", SquadMember.MemberRole);

            (await Read("newcomer")).Should().HaveCount(7, "the calendar is the squad's, not the members'");
        }

        [Theory]
        [InlineData(Pending)]
        [InlineData(Stranger)]
        public async Task ShouldShowNothing_ToAPendingRequestOrAnotherSquadsMember(string userId)
        {
            _f.DailyRun();

            (await Read(userId)).Should().BeEmpty();
            (await Read(userId, _f.Squad.Id)).Should().BeEmpty("naming the squad does not get round it");
        }

        [Fact]
        public async Task ShouldLeaveOutADaySkippedOffTheSeries()
        {
            var run = _f.DailyRun();
            SquadEventRules.SkipDay(run, SquadEventRules.SessionOn(run, new DateOnly(2026, 9, 30))!);

            (await Read(Member)).Select(s => s.OccurrenceDate).Should().NotContain("2026-09-30");
        }

        [Fact]
        public async Task ShouldSayWhoHasDoneEachSession_OutOfTheMembersNow()
        {
            var run = _f.DailyRun();
            _f.CheckIn(run, Member, new DateOnly(2026, 9, 28));
            _f.CheckIn(run, OtherMember, new DateOnly(2026, 9, 28));
            _f.CheckIn(run, "someone-who-left", new DateOnly(2026, 9, 28));

            var monday = (await Read(Member)).First(s => s.OccurrenceDate == "2026-09-28");

            monday.CheckedIn.Should().BeTrue();
            monday.DoneBy.Select(d => d.Name).Should().BeEquivalentTo(new[] { "Minh", "lan" }, "nickname, else the email's name");
            monday.MemberCount.Should().Be(3, "approved members only; the pending request is not one");
            (await Read(Leader)).First(s => s.OccurrenceDate == "2026-09-28").CheckedIn.Should().BeFalse();
        }

        [Fact]
        public async Task ShouldLetOnlyTheLeaderManageAnEvent()
        {
            _f.DailyRun();

            (await Read(Leader)).Should().OnlyContain(s => s.CanManage, "the leader manages every event");
            (await Read(Member)).Should().OnlyContain(s => !s.CanManage, "making it does not make it theirs");
            (await Read(OtherMember)).Should().OnlyContain(s => !s.CanManage);
            (await Read(OtherMember)).First().CreatedByName.Should().Be("Minh");
        }

        [Fact]
        public async Task ShouldFileASessionUnderItsLocalDay_NotTheUtcOne()
        {
            // 06:00 local is 23:00 UTC the day before.
            _f.DailyRun();

            var first = (await Read(Member)).First();

            first.Start.Should().Be(Utc(2026, 9, 28, 6, 0));
            first.OccurrenceDate.Should().Be("2026-09-28");
        }
    }
}
