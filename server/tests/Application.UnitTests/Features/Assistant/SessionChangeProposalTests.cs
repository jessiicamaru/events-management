using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using HabitTracker.Application.Common;
using HabitTracker.Application.Features.Assistant.Commands;
using HabitTracker.Application.Features.Assistant.Harness;
using HabitTracker.Application.Features.Assistant.Queries;
using HabitTracker.Application.Features.Assistant.Scheduling;
using HabitTracker.Application.Features.Assistant.Tools;
using HabitTracker.Application.Features.Events.Commands;
using HabitTracker.Application.Features.Events.Queries;
using HabitTracker.Application.Features.Habits.Queries;
using HabitTracker.Application.Tests.TestDoubles;
using HabitTracker.Domain.Entities;
using HabitTracker.Domain.Interfaces;
using MediatR;
using Moq;
using Xunit;

namespace HabitTracker.Application.Tests.Features.Assistant
{
    /// <summary>
    /// propose_change and what the card's button then does: move or delete one session, never a
    /// series, and only while the session is still what the card shows.
    /// </summary>
    public class SessionChangeProposalTests
    {
        private const string UserId = "user-1";
        private static readonly TimeSpan Offset = StreakCalculator.DefaultDayBoundaryOffset;

        // 14:00 on Monday 28 September 2026, local.
        private static readonly DateTime Now = Utc(2026, 9, 28, 14, 0);
        private static readonly ToolContext Context = new(UserId, Now, Offset, Guid.NewGuid(), "call-1");

        private readonly Mock<ISender> _sender = new();
        private readonly Mock<IEventRepository> _eventRepository = new();
        private readonly InMemoryAssistantRepository _repository = new();
        private readonly FixedTimeProvider _clock = new(Now);
        private readonly List<Event> _events = new();
        private readonly List<object> _sent = new();
        private readonly Habit _run = new() { Name = "Chạy bộ" };
        private readonly Event _runSeries;
        private readonly Event _gym;
        private readonly Guid _movedDayId = Guid.NewGuid();
        private bool _commandsSucceed = true;

        public SessionChangeProposalTests()
        {
            _runSeries = new Event
            {
                Title = "Chạy bộ",
                UserId = UserId,
                HabitId = _run.Id.ToString(),
                StartTime = Utc(2026, 9, 21, 18, 0),
                EndTime = Utc(2026, 9, 21, 18, 45),
                TargetDuration = TimeSpan.FromMinutes(45),
                RecurrenceRule = "RRULE:FREQ=DAILY",
            };
            _gym = new Event
            {
                Title = "Gym",
                UserId = UserId,
                StartTime = Utc(2026, 9, 30, 18, 0),
                EndTime = Utc(2026, 9, 30, 19, 0),
            };
            _events.AddRange(new[] { _runSeries, _gym });

            _sender.Setup(s => s.Send(It.IsAny<GetEventsQuery>(), It.IsAny<CancellationToken>())).ReturnsAsync(() => _events);
            _sender.Setup(s => s.Send(It.IsAny<GetHabitsQuery>(), It.IsAny<CancellationToken>())).ReturnsAsync(new[] { _run });
            _sender.Setup(s => s.Send(It.IsAny<UpdateEventCommand>(), It.IsAny<CancellationToken>()))
                .Callback<IRequest<bool>, CancellationToken>((c, _) => _sent.Add(c))
                .ReturnsAsync(() => _commandsSucceed);
            _sender.Setup(s => s.Send(It.IsAny<DeleteEventCommand>(), It.IsAny<CancellationToken>()))
                .Callback<IRequest<bool>, CancellationToken>((c, _) => _sent.Add(c))
                .ReturnsAsync(() => _commandsSucceed);

            _eventRepository.Setup(r => r.GetByIdAsync(It.IsAny<Guid>()))
                .ReturnsAsync((Guid id) => _events.FirstOrDefault(e => e.Id == id));
            // What UpdateEventCommand leaves behind when it moves one day of a series.
            _eventRepository.Setup(r => r.GetOccurrenceChildAsync(_runSeries.Id, It.IsAny<DateTime>()))
                .ReturnsAsync(new Event { Id = _movedDayId, ParentEventId = _runSeries.Id });
        }

        /// <summary>A local wall-clock time as UTC.</summary>
        private static DateTime Utc(int year, int month, int day, int hour, int minute) =>
            DateTime.SpecifyKind(new DateTime(year, month, day, hour, minute, 0) - Offset, DateTimeKind.Utc);

        private static string Iso(DateTime utc) => ToolJson.Local(utc, Offset);

        private ProposeChangeTool Tool => new(_sender.Object, _repository);

        private ApplyAssistantProposalCommandHandler Apply =>
            new(_repository, _eventRepository.Object, _sender.Object, new PassThroughUnitOfWork(), _clock);

        private UndoAssistantProposalCommandHandler Undo =>
            new(_repository, _eventRepository.Object, _sender.Object, new PassThroughUnitOfWork(), _clock);

        private Task<ToolResult> Propose(object args) =>
            Tool.ExecuteAsync(Context, JsonSerializer.SerializeToElement(args), CancellationToken.None);

        /// <summary>Tomorrow's run, 18:00, moved to 19:00.</summary>
        private async Task<AssistantProposal> ProposeMovingTomorrowsRun()
        {
            var result = await Propose(new
            {
                action = "move",
                eventId = _runSeries.Id.ToString(),
                start = Iso(Utc(2026, 9, 29, 18, 0)),
                newStart = Iso(Utc(2026, 9, 29, 19, 0)),
            });
            result.IsError.Should().BeFalse(result.Json);
            return _repository.Proposals.Last();
        }

        private async Task<AssistantProposal> ProposeDeletingTheGym()
        {
            var result = await Propose(new { action = "delete", eventId = _gym.Id.ToString(), start = Iso(_gym.StartTime) });
            result.IsError.Should().BeFalse(result.Json);
            return _repository.Proposals.Last();
        }

        // ── propose_change ───────────────────────────────────────────────────────────────

        [Fact]
        public async Task Propose_ShouldRecordOneDayOfTheSeries_AndChangeNothing()
        {
            var proposal = await ProposeMovingTomorrowsRun();

            proposal.Kind.Should().Be(AssistantProposalKind.Move);
            proposal.ToolCallId.Should().Be("call-1");
            var change = SessionChange.FromJson(proposal.PayloadJson);
            change.EventId.Should().Be(_runSeries.Id);
            change.OccurrenceUtc.Should().Be(Utc(2026, 9, 29, 18, 0), "the day of the series it moves");
            change.FromStartUtc.Should().Be(Utc(2026, 9, 29, 18, 0));
            change.FromEndUtc.Should().Be(Utc(2026, 9, 29, 18, 45));
            change.ToStartUtc.Should().Be(Utc(2026, 9, 29, 19, 0));
            change.ToEndUtc.Should().Be(Utc(2026, 9, 29, 19, 45), "the session keeps its length");
            change.HabitName.Should().Be("Chạy bộ");
            _sent.Should().BeEmpty("proposing writes nothing to the calendar");
        }

        [Fact]
        public async Task Propose_ShouldNameWhatTheNewTimeClashesWith_ButNotTheSessionItself()
        {
            var result = await Propose(new
            {
                action = "move",
                eventId = _runSeries.Id.ToString(),
                start = Iso(Utc(2026, 9, 30, 18, 0)),
                newStart = Iso(Utc(2026, 9, 30, 18, 30)),
            });

            result.IsError.Should().BeFalse(result.Json);
            SessionChange.FromJson(_repository.Proposals.Single().PayloadJson).Conflicts
                .Should().Equal(new ScheduleConflict("2026-09-30", "Gym"));
        }

        [Fact]
        public async Task Propose_ShouldRecordADelete_OfAnEventThatDoesNotRepeat()
        {
            var proposal = await ProposeDeletingTheGym();

            proposal.Kind.Should().Be(AssistantProposalKind.Delete);
            var change = SessionChange.FromJson(proposal.PayloadJson);
            change.EventId.Should().Be(_gym.Id);
            change.OccurrenceUtc.Should().BeNull();
            change.ToStartUtc.Should().BeNull();
        }

        [Fact]
        public async Task Propose_ShouldRefuseASessionThatIsAlreadyDone()
        {
            var done = new Event
            {
                Title = "Chạy bộ",
                UserId = UserId,
                HabitId = _runSeries.HabitId,
                ParentEventId = _runSeries.Id,
                ExceptionDate = Utc(2026, 9, 28, 18, 0),
                StartTime = Utc(2026, 9, 28, 18, 0),
                EndTime = Utc(2026, 9, 28, 18, 45),
                IsCompleted = true,
            };
            _events.Add(done);

            var result = await Propose(new { action = "delete", eventId = done.Id.ToString(), start = Iso(done.StartTime) });

            result.IsError.Should().BeTrue();
            result.Json.Should().Contain("already done");
            _repository.Proposals.Should().BeEmpty();
        }

        public static IEnumerable<object[]> Refusals() => new[]
        {
            new object[] { new { action = "rename", eventId = Guid.NewGuid().ToString(), start = "2026-09-29T18:00+07:00" }, "'action'" },
            new object[] { new { action = "move", eventId = "x", start = "2026-09-29T18:00+07:00" }, "'eventId'" },
            new object[] { new { action = "move", eventId = Guid.NewGuid().ToString(), start = "2026-09-29T18:00+07:00" }, "'newStart'" },
        };

        [Theory]
        [MemberData(nameof(Refusals))]
        public async Task Propose_ShouldRefuseArgumentsItCannotUse(object args, string message)
        {
            var result = await Propose(args);

            result.IsError.Should().BeTrue();
            result.Json.Should().Contain(message);
        }

        [Fact]
        public async Task Propose_ShouldRefuseAStartThatIsNotADayOfThatEvent()
        {
            // The series runs at 18:00; nothing of it starts at 17:00.
            var result = await Propose(new
            {
                action = "delete",
                eventId = _runSeries.Id.ToString(),
                start = Iso(Utc(2026, 9, 29, 17, 0)),
            });

            result.IsError.Should().BeTrue();
            result.Json.Should().Contain("No session has that eventId at that start");
        }

        [Fact]
        public async Task Propose_ShouldRefuseMovingIntoThePast()
        {
            var result = await Propose(new
            {
                action = "move",
                eventId = _gym.Id.ToString(),
                start = Iso(_gym.StartTime),
                newStart = Iso(Utc(2026, 9, 28, 9, 0)),
            });

            result.IsError.Should().BeTrue();
            result.Json.Should().Contain("in the past");
        }

        // ── Apply ────────────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Apply_ShouldMoveOnlyThatDayOfTheSeries_KeepingEverythingElse()
        {
            var proposal = await ProposeMovingTomorrowsRun();

            var result = await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Done);
            var update = _sent.OfType<UpdateEventCommand>().Single();
            update.EventId.Should().Be(_runSeries.Id);
            update.EditScope.Should().Be("ThisOccurrence", "never the whole series");
            update.OriginalOccurrenceDate.Should().Be(Utc(2026, 9, 29, 18, 0));
            update.StartTime.Should().Be(Utc(2026, 9, 29, 19, 0));
            update.EndTime.Should().Be(Utc(2026, 9, 29, 19, 45));
            update.Title.Should().Be("Chạy bộ");
            update.HabitId.Should().Be(_runSeries.HabitId);
            update.RecurrenceRule.Should().BeNull();
            update.ReminderMinutesBefore.Should().BeNull("null keeps the reminders");
            update.UserId.Should().Be(UserId);

            proposal.Status.Should().Be(AssistantProposalStatus.Applied);
            proposal.ChangedEventId.Should().Be(_movedDayId, "undo moves the split-off day back");
        }

        [Fact]
        public async Task Apply_ShouldMoveAnEventThatDoesNotRepeat_AsItself()
        {
            var result = await Propose(new
            {
                action = "move",
                eventId = _gym.Id.ToString(),
                start = Iso(_gym.StartTime),
                newStart = Iso(Utc(2026, 10, 1, 7, 0)),
            });
            result.IsError.Should().BeFalse(result.Json);
            var proposal = _repository.Proposals.Single();

            await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            var update = _sent.OfType<UpdateEventCommand>().Single();
            update.EventId.Should().Be(_gym.Id);
            update.EditScope.Should().Be("ThisOccurrence");
            update.OriginalOccurrenceDate.Should().BeNull();
            proposal.ChangedEventId.Should().Be(_gym.Id);
        }

        [Fact]
        public async Task Apply_ShouldDeleteOneDayOfTheSeries()
        {
            await Propose(new { action = "delete", eventId = _runSeries.Id.ToString(), start = Iso(Utc(2026, 9, 29, 18, 0)) });
            var proposal = _repository.Proposals.Single();

            await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            var delete = _sent.OfType<DeleteEventCommand>().Single();
            delete.EventId.Should().Be(_runSeries.Id);
            delete.DeleteScope.Should().Be("ThisOccurrence", "never the whole series");
            delete.OriginalOccurrenceDate.Should().Be(Utc(2026, 9, 29, 18, 0));
            delete.UserId.Should().Be(UserId);
            proposal.Status.Should().Be(AssistantProposalStatus.Applied);
        }

        [Fact]
        public async Task Apply_ShouldDeleteAnEventThatDoesNotRepeat_WithTheSameNarrowScope()
        {
            var proposal = await ProposeDeletingTheGym();

            await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            var delete = _sent.OfType<DeleteEventCommand>().Single();
            delete.EventId.Should().Be(_gym.Id);
            delete.DeleteScope.Should().Be("ThisOccurrence");
            delete.OriginalOccurrenceDate.Should().BeNull();
        }

        [Fact]
        public async Task Apply_ShouldRefuseAsStale_WhenTheSessionWasMovedSince()
        {
            var proposal = await ProposeDeletingTheGym();
            _gym.StartTime = _gym.StartTime.AddHours(1);
            _gym.EndTime = _gym.EndTime.AddHours(1);

            var result = await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Stale);
            _sent.Should().BeEmpty();
            proposal.Status.Should().Be(AssistantProposalStatus.Pending);
        }

        [Fact]
        public async Task Apply_ShouldRefuseAsStale_WhenTheDayWasDoneSince()
        {
            var proposal = await ProposeMovingTomorrowsRun();
            // Ticking tomorrow off splits that day from the series, done.
            _events.Add(new Event
            {
                Title = "Chạy bộ",
                UserId = UserId,
                HabitId = _runSeries.HabitId,
                ParentEventId = _runSeries.Id,
                ExceptionDate = Utc(2026, 9, 29, 18, 0),
                StartTime = Utc(2026, 9, 29, 18, 0),
                EndTime = Utc(2026, 9, 29, 18, 45),
                IsCompleted = true,
            });

            var result = await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Stale);
            _sent.Should().BeEmpty();
        }

        [Fact]
        public async Task Apply_ShouldRefuseAsStale_WhenAnEventThatDoesNotRepeatWasDoneSince()
        {
            // A day of a series that gets done becomes a row of its own, so it is not found at all;
            // an event that does not repeat is found, and only its done flag tells.
            var proposal = await ProposeDeletingTheGym();
            _gym.IsCompleted = true;

            var result = await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Stale);
            _sent.Should().BeEmpty();
        }

        [Fact]
        public async Task Apply_ShouldLeaveTheProposalPending_WhenTheCalendarRefuses()
        {
            var proposal = await ProposeDeletingTheGym();
            _commandsSucceed = false;

            var result = await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Refused);
            proposal.Status.Should().Be(AssistantProposalStatus.Pending);
        }

        // ── Undo ─────────────────────────────────────────────────────────────────────────

        /// <summary>Tomorrow's run moved to 19:00 and applied; the split-off day it left is in the calendar.</summary>
        private async Task<AssistantProposal> MovedTomorrowsRun()
        {
            var proposal = await ProposeMovingTomorrowsRun();
            await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);
            _events.Add(new Event
            {
                Id = _movedDayId,
                Title = "Chạy bộ",
                UserId = UserId,
                HabitId = _runSeries.HabitId,
                ParentEventId = _runSeries.Id,
                ExceptionDate = Utc(2026, 9, 29, 18, 0),
                StartTime = Utc(2026, 9, 29, 19, 0),
                EndTime = Utc(2026, 9, 29, 19, 45),
            });
            _sent.Clear();
            return proposal;
        }

        [Fact]
        public async Task Undo_ShouldMoveTheSessionBackToWhereItWas()
        {
            var proposal = await MovedTomorrowsRun();

            var result = await Undo.Handle(new UndoAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Done);
            var update = _sent.OfType<UpdateEventCommand>().Single();
            update.EventId.Should().Be(_movedDayId, "the day it moved is its own row now");
            update.EditScope.Should().Be("ThisOccurrence");
            update.OriginalOccurrenceDate.Should().BeNull();
            update.StartTime.Should().Be(Utc(2026, 9, 29, 18, 0));
            update.EndTime.Should().Be(Utc(2026, 9, 29, 18, 45));
            proposal.Status.Should().Be(AssistantProposalStatus.Undone);
        }

        [Fact]
        public async Task Undo_ShouldRefuseAsStale_WhenTheSessionWasChangedAgain()
        {
            var proposal = await MovedTomorrowsRun();
            _events.Single(e => e.Id == _movedDayId).StartTime = Utc(2026, 9, 29, 20, 0);

            var result = await Undo.Handle(new UndoAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Stale);
            _sent.Should().BeEmpty();
            proposal.Status.Should().Be(AssistantProposalStatus.Applied);
        }

        [Fact]
        public async Task Undo_ShouldRefuseADelete()
        {
            var proposal = await ProposeDeletingTheGym();
            await Apply.Handle(new ApplyAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);
            _sent.Clear();

            var result = await Undo.Handle(new UndoAssistantProposalCommand(UserId, proposal.Id), CancellationToken.None);

            result.Outcome.Should().Be(ProposalActionOutcome.Refused);
            _sent.Should().BeEmpty();
            proposal.Status.Should().Be(AssistantProposalStatus.Applied);
        }

        // ── The card ─────────────────────────────────────────────────────────────────────

        [Fact]
        public async Task Dto_ShouldShowAMoveAsFromAndTo_InLocalTime()
        {
            var proposal = await ProposeMovingTomorrowsRun();

            var dto = AssistantProposalDto.From(proposal);

            dto.Kind.Should().Be("move");
            dto.FromDate.Should().Be("2026-09-29");
            dto.FromStart.Should().Be("18:00");
            dto.FromEnd.Should().Be("18:45");
            dto.FirstDate.Should().Be("2026-09-29");
            dto.Start.Should().Be("19:00");
            dto.End.Should().Be("19:45");
            dto.Days.Should().BeEmpty();
            dto.HabitName.Should().Be("Chạy bộ");
        }

        [Fact]
        public async Task Dto_ShouldShowADeleteAtTheSessionsOwnTime()
        {
            var dto = AssistantProposalDto.From(await ProposeDeletingTheGym());

            dto.Kind.Should().Be("delete");
            dto.FirstDate.Should().Be("2026-09-30");
            dto.Start.Should().Be("18:00");
            dto.End.Should().Be("19:00");
            dto.FromDate.Should().BeNull();
        }
    }
}
