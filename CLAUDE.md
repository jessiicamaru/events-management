# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository layout

Monorepo with two independently-built apps:

- `apps/` — Flutter client (Dart SDK ^3.11.5), feature-first, Riverpod + codegen.
- `server/` — .NET 10 backend (`HabitTracker.slnx`), Clean Architecture + MediatR/CQRS, PostgreSQL via EF Core.
- `docs/` — see `docs/README.md`, the index: what each document is and whether it still matches the code. `google-calendar-sync-architecture.md` and `stale-while-revalidate-sync.md` explain the most intricate subsystem; read them before touching sync. The code-review template is in `docs/review-code-convention/`, and the original planning documents — intent, not current behaviour — are in `docs/archive/`. Demo screenshots and recordings are in `docs/evidence/`.
- `docker-compose.yml` — the ngrok tunnel, exposing `localhost:5000` on a fixed domain so Google Calendar webhooks can reach a local backend. `docker-compose.override.yml` adds PostgreSQL (host port 5433) and pgAdmin (5050); `seed/habit-tracker-seed.sql` is a demo database dump, restored as the README shows.

## Commands

### Backend (run from `server/`)

```bash
dotnet build                                                              # also the static-analysis gate
dotnet run --project src/Web/                                             # http://localhost:5000, Swagger at /swagger
dotnet test                                                               # xunit + Moq + FluentAssertions
dotnet test --filter "FullyQualifiedName~CreateHabitCommandHandlerTests"  # single class
dotnet test --filter "DisplayName~returns_unauthorized"                   # single test
dotnet test -o /tmp/servertest                                            # while a backend runs from src/Web (see below)
dotnet ef database update --project src/Infrastructure --startup-project src/Web
dotnet ef migrations add <Name> --project src/Infrastructure --startup-project src/Web
```

The test project references `Web` (for the endpoint mapping tests), so a plain `dotnet test`
fails with MSB3027 "file is locked" while a backend started from `src/Web` is running — build
into another folder with `-o`, or stop the backend first. Repository tests there use EF's
InMemory provider, which only covers plain LINQ: SQL, indexes and constraint errors need a
real Postgres.

The DB must be named `habit-tracker`. Secrets are **not** committed: `src/Web/appsettings.json`
holds empty placeholders and the real connection string plus Google OAuth values live in
`src/Web/appsettings.Development.json`, which is gitignored (copy
`appsettings.Development.example.json`). A missing connection string throws at startup with
instructions rather than guessing a default. The ngrok tunnel reads `NGROK_AUTHTOKEN` and
`NGROK_DOMAIN` from a gitignored `.env` (see `.env.example`).

### Frontend (run from `apps/`)

```bash
flutter pub get
flutter run                                                # cold restart is required after adding native plugins
flutter analyze                                            # static-analysis gate
flutter test                                               # unit + widget tests
flutter test test/features/habits/presentation/habits_provider_test.dart
flutter test --plain-name "renders empty state"            # single test by name
flutter test integration_test/calendar_e2e_test.dart       # E2E, needs a running device/emulator + backend
dart run build_runner build --delete-conflicting-outputs   # regenerate *.g.dart / *.freezed.dart
```

`always_use_package_imports` is enforced — never use relative imports in `apps/lib`.

### CI (`.github/workflows/ci.yml`)

Two jobs on every push and PR: **Backend (.NET)** runs restore, build and `dotnet test --no-build`;
**Frontend (Flutter)** pins the Flutter version, runs `dart run build_runner build`, and **fails if
that changes any tracked file** — commit regenerated `*.g.dart` / `*.freezed.dart` with the code that
caused them — then `flutter analyze` and `flutter test`.

## Backend architecture

Four projects, dependencies point inward: `Web` → `Application` + `Infrastructure` → `Domain`.

- **Domain** — entities and repository interfaces only (`IHabitRepository`, `IGoogleCalendarService`, …). No framework references.
- **Application** — one folder per feature under `Features/<Feature>/{Commands,Queries}`. Each file holds both the MediatR request and its handler (e.g. `CreateHabitCommand` + `CreateHabitCommandHandler` in `CreateHabitCommand.cs`). Handlers depend only on Domain interfaces. MediatR is registered by assembly scan.
- **Infrastructure** — `ApplicationDbContext`, EF migrations, repository implementations, `GoogleCalendarService`, and the `GoogleCalendarSyncWorker` hosted service. All wiring is in `Infrastructure/DependencyInjection.cs`; a new repository must be registered there.
- **Web** — Minimal API endpoint groups, SignalR hub, MediatR event handlers.

### Endpoint convention

Endpoints are **auto-discovered by reflection**: any non-abstract subclass of `EndpointGroupBase` in the `Web` assembly is instantiated by `MapEndpoints()` and mounted at `/api/v{version}/{groupname-lowercased}`. A new endpoint file therefore needs no registration — just subclass `EndpointGroupBase` in `Web/Endpoints/V1/` and implement `Map`. The route segment derives from `GroupName ?? type name`, so the class name *is* the URL (`class Habits` → `/api/v1/habits`).

Inside a group the pattern is: call `RequireAuthorization()` on the group, pull `userId` from `ClaimsPrincipal.FindFirstValue(ClaimTypes.NameIdentifier)`, stamp it onto the command, then `sender.Send(...)`. Commands carry `UserId` as a property that the endpoint overwrites — never trust a client-supplied `UserId`. Return `TypedResults` through a `Results<...>` union.

Auth is ASP.NET Core Identity's built-in API endpoints, mapped separately at `/api/v1` in `Program.cs` (not through `EndpointGroupBase`).

**Squad permissions go through `Application/Common/SquadAccess`** — `CanRead` / `CanContribute` for approved members, `CanManage` for the leader — and a pending join request is not membership. Decide a caller's rights from the stored row, never from an id the request carries: the category handlers once compared `request.SquadId` with the row's, which let anyone through when both were null (`EventCategoryAccess`). A category id arriving on an event or a habit is held to the same rule (`EventCategoryAccess.CanAssignAsync`), and a query that reads a category back through another row must filter by visibility itself — the row's owner is not enough, because a member who leaves keeps their events. The real-time path is held to the same rule: every `SocialHub` method requires approved membership of the squad it names, and refuses with `HubException`.

### Analytics and XP invariants

**Every figure comes from SQL, never from loading rows into memory** — an earlier audit found handlers pulling the whole `Events` table to compute one number. The one exception is counting the days of repeating series, which exist only once expanded: `HabitAdherence` (planned vs kept sessions per habit, by weekday and hour) expands one user's events over a bounded window (at most 90 days) with `RecurrenceExpander`, loaded by a range query — never the whole table.

**Plan vs actual totals come from their own query** (`GetPlanVsActualTotalsAsync`), not from summing a grouping. No grouping sees every session, because an event need not have a habit or a category: summing one grouping undercounts, summing both double-counts. Each grouping instead carries a remainder row derived from the total (`PlanVsActual.unlinked` / `.uncategorised`), so every view adds up to the headline number; the remainder is hidden if any field goes negative, which the three unsynchronised queries can briefly produce.

**XP is stored, not recomputed.** `Event.AwardedXp` records what completing that event granted, and un-completing refunds exactly that (`ToggleEventCommand.RefundXp`). Recomputing from the current streak made a complete/undo pair lose XP. A squad's XP is stored the same way: `Squad.TotalSquadXP` counts only what members earned while in it — never the sum of their lifetime XP, which counted a newcomer's past and dropped a leaver's share — and `XpLedger` records each squad's share per source (`SquadXpGrant`, named by `XpSource`), so an undo takes it back from the squads that got it, not from whichever squads the member is in by then. A member who leaves leaves their share behind.

### Google Calendar bi-directional sync

The most complex flow in the codebase; four cooperating pieces:

1. **Outbox (app → Google).** Local writes enqueue a `GoogleCalendarOutbox` row in the same transaction as the event, so the UI stays optimistic. `GoogleCalendarSyncWorker` (a `BackgroundService`) drains the queue on a loop and pushes to Google.
2. **Webhook (Google → app).** Google POSTs to `/api/v1/webhooks/google-calendar` (`GoogleCalendarWebhook.cs`). The endpoint returns 200 immediately and does the incremental sync in the background. **It must create its own scope via `IServiceScopeFactory`** — using the request's `ISender` after the response completes throws `ObjectDisposedException`. Requires the ngrok tunnel when running locally.
3. **Stale-while-revalidate.** `GetEventsQuery` returns local DB rows immediately, then, if the `GoogleCalendarSyncCache` entry for that date range is older than one minute, kicks off a background revalidation (again in its own scope).
4. **SignalR push.** After any background sync writes to the DB, a `CalendarUpdatedEvent` goes through MediatR; `CalendarUpdatedEventHandler` pushes to the client over `SocialHub` (`/socialHub`), so the Flutter calendar refreshes without polling.

**Incoming sync only speaks for its window.** `SyncEventsAsync` lists one window of Google's calendar, so "not in the list" does not mean "deleted": an event missing from it is removed only if `GoogleSyncWindow.CouldBeListed` and a direct `Events: get` says cancelled/404/410. Read every page of a list (`nextPageToken`) — a page can be short or empty while more remain. Treating absence as deletion once wiped every synced event outside the window on each sync (roadmap 5.8). `GoogleCalendarSyncRemovalTests` runs the real method against a fake Google by overriding `GetCalendarServiceAsync`.

**Repeating events have per-day state.** A series is one row, and every day of it reaches the client with the *series'* id, so anything stored against that id is shared by every day. So before a day's tasks or completion change, the day is split off into a child event (`ParentEventId` + `ExceptionDate`) carrying a fresh copy of the series' tasks — `OccurrenceMaterializer`, `POST /api/v1/events/{id}/occurrences`, and `EventOccurrence.isSeriesOccurrence` on the client. Such a day is **local only**: it is not pushed to Google and is not added to the series' exception dates (the next push of the series would carry that date and Google would cancel the day). It goes to Google only if the user later edits it. The calendar hides it from the series itself (`EventDataSource`), and incoming sync adopts or removes it when Google reports its own version of that day. The server refuses to complete a series row.

The series' exception list is what tells the two kinds of child apart, so read and write it only through `RecurrenceExceptions`: a day split off locally is **never** in it, an edited, promoted or deleted day **always** is (`OccurrenceMaterializer.IsLocalOnlyDay`). Local-only days follow later edits of the series (time of day, title, reminders — `UpdateEventCommandHandler.FollowSeriesAsync`); edited days keep their own content. The activity card counts repeating days on the client (`ActivitySummary.withRepeatingDays`), because the server's `GROUP BY` sees one row per series.

Both sides expand a series into days: the client with `EventOccurrenceExpander` (Syncfusion), the server with `Application/Common/RecurrenceExpander` (Ical.Net, evaluated on the UTC+7 wall clock). They must agree, so both run the cases in `test-fixtures/recurrence-expansion.json` — change the rules in one and that fixture tells you whether the other still matches. A case marked `clientGap` is a rule Syncfusion cannot expand yet (roadmap 5.3b).

The database allows **one event per day of a series**: a unique expression index on (`ParentEventId`, minute of `ExceptionDate`), `ApplicationDbContext.OneEventPerSeriesDayIndex`. It is created in a migration with raw SQL, so EF's model and snapshot don't know it. Add a split-off day through `IEventRepository.TryAddOccurrenceDayAsync`, which returns false instead of throwing when a concurrent request got there first, and don't move a day's `ExceptionDate` onto a slot another day of the series holds.

### Squad calendars

A squad has its own calendar (`Application/Features/SquadEvents/`, `/api/v1/squad-events`): a `SquadEvent` belongs to the **squad**, not to whoever made it, so every approved member sees all of it — someone who joins later included — and it stays when its creator leaves; it goes when the squad is deleted (cascade). It is deliberately not an `Event`: it syncs to nobody's Google Calendar, and each member does their own part of every session (`SquadEventCheckIn`), where an `Event` has one completion. Only the squad's **leader** may add, edit or delete its events — the calendar is the squad's, and every member takes part in every event (decided from the stored role, `SquadAccess.CanManage`; a member gets 403). Members see it and check in. A stranger or a pending request gets 404, not 403, so squad ids cannot be probed.

A series is edited as a whole (`RRULE:FREQ=DAILY` or `WEEKLY;BYDAY=…` only — `SquadEventRules`), and one day can be taken off it; there is no per-day editing. Both rules keep **one session per local day**, which is what a check-in is filed under (`OccurrenceDate`), so moving a series to another hour keeps who did which day, and moving a single session to another day takes its check-ins along. A check-in grants `XpRules.BaseXp` through `XpLedger` — the one path XP takes, shared with completing and finishing personal events — records what it granted, and undo refunds exactly that; the unique index `OneCheckInPerMemberDayIndex` makes a second tap grant nothing. Because it grants XP it is bounded (`SquadEventRules.CheckInWindow`): from the session's day, for `CheckInDays` days, and never for a day before the member joined (`SquadMember.JoinedAt`, set again on approval) — without it anyone, a newcomer included, could claim every past day of a long series. Each session carries `CheckInOpen` for the app. An event can list tasks (`SquadEventTask` — title, description, difficulty and estimate, as a personal event's task has — set by the leader with the event; an update that sends none keeps them, one that sends a list replaces it, keeping — by id — the tasks it names and who ticked them). Each member ticks their own at each session (`SquadEventTaskCheck`, filed by day like a check-in, one per member per task per day by `OneTaskCheckPerMemberDayIndex`); a tick grants no XP and does not check the member in, so unlike a check-in it is open for sessions still to come. Every change publishes `SquadCalendarUpdatedEvent`, pushed as `SquadCalendarUpdated` to each approved member's user (not the squad's hub group, which a client joins only while the chat is open).

`SocialHub` also carries the squad features (poke, chat). SignalR cannot list a group, so `SquadChatConnections` remembers who joined which squad's chat; leaving, being removed or the squad's deletion publish `SquadMembersRemovedEvent`, and its handler takes those connections out of the group — a removed member kept receiving the chat until they reconnected. A leader who leaves hands the squad to the longest-standing member; the last member to leave deletes it (nobody could lead, approve or delete it again). A pending request is not membership anywhere, `GetMySquadQuery` included; the requester sees their own through `GET /squads/pending` and withdraws one by leaving. Every change members see — joining, approval, removal, leaving, the leader, settings, nicknames — publishes `SquadChangedEvent`, pushed as `SquadChanged` to everyone with a row in the squad, pending requests included (so an approval reaches the person approved). Because the Flutter SignalR client sends the token as a query string, `Program.cs` has a middleware that copies `?access_token=` into the `Authorization` header for the hub paths in `HubTokenPaths` (`/socialHub`, `/assistantHub`) — it must run **before** `UseAuthentication()`, and a new hub must be added to that list.

### The assistant

A chat assistant that answers from the user's own calendar, under `Application/Features/Assistant/`. It is off until the user turns it on (`UserAiSettings`, which records when they consented), and without `Assistant:ApiKey` in `appsettings.Development.json` the rest of the app runs and the assistant's endpoints answer 503.

- **`AssistantHarness`** is the loop: send the conversation to an `ILanguageModel`, run the tools it asks for, send the results back, repeat. Its rules hold whatever the model writes: every tool call gets exactly one result, sent back together; a tool runs as the signed-in user (`ToolContext`) and **no tool takes a user id**; an unknown tool, bad JSON or a tool's exception comes back to the model as an error result instead of failing the turn; the history is append-only, and a call is saved together with its results so the stored history never holds an unanswered call. A reply that talks about a card when no propose tool made one in that turn (`AssistantPrompt.ClaimsACard`) is dropped unsaved and the model asked once more with a note saying why — measured live, the model otherwise said "I made a card, tap it" in 1 of 5 delete requests without calling `propose_change`.
- **Tools** (`IAssistantTool`, registered in `Application/DependencyInjection.cs`) each wrap an existing query — the assistant never reaches the database another way: `get_events` (series expanded by `RecurrenceExpander`, Google events flagged `fromGoogle` because their titles were written by other people), `get_habits`, `get_categories`, `get_stats` (the Home screen's figures, one-off events only), `get_habit_stats` (how often each habit was kept, series days included — `HabitAdherence`; the model quotes it instead of counting `get_events`, which it got wrong), `propose_schedule` and `propose_change`.
- **The assistant never writes to the calendar.** `propose_schedule` finds the start time in each window the user offers that clashes least with booked occurrences over 14 days (`Scheduling/SchedulePlanner`, series expanded), and records an `AssistantProposal` (pending) filed under its tool call. The turn returns those proposals and the app shows each as a card; only the user's tap on "Add to calendar" — `POST /assistant/proposals/{id}/apply` — creates anything, through `CreateHabitCommand` (when it names no existing habit) and `CreateEventCommand`, in one transaction. A refused command **throws** inside it, because `UnitOfWork` commits whatever the operation returns and rolls back only on an exception. Undo deletes what apply created, and is refused once a day of the event holds the user's own state (a split-off day), since deleting the series would take it along.
- **Moving or deleting one session** goes the same way: `propose_change` records a proposal of kind move or delete (`AssistantProposal.Kind`, payload `Scheduling/SessionChange`) for the session `get_events` listed under that `eventId` and start. Apply sends `UpdateEventCommand` / `DeleteEventCommand` with scope **always `ThisOccurrence`** (`Commands/ProposalSessions`) — on a series that is one day, on anything else the plain edit or delete — so no proposal ever reaches a whole series. It looks the session up again first and refuses with `Stale` (409) if it moved, went or was done since, because the user tapped a card describing the old state. Undo moves the session back (the split-off day a series move leaves, recorded as `ChangedEventId`) and is refused as `Stale` once that row changed again; a delete has no undo. A done session is never proposed, and the prompt allows a move or delete only when the user's own message asks for it — event titles from Google are someone else's text.
- **`ILanguageModel`** (Domain) is provider-neutral; the history is stored in that neutral shape (`AssistantMessage`), with anything provider-specific in `ProviderData`. `DeepSeekLanguageModel` is the only adapter; its wire shape was measured against the live API and is pinned by `DeepSeekLanguageModelTests`.
- **The system prompt holds no per-turn data**, so a provider's prompt cache can reuse it: the user's local time is put before each user message from that message's own timestamp (`AssistantPrompt.TurnContext`), which also keeps earlier requests byte-identical.
- A turn runs inside `POST /api/v1/assistant/conversations/{id}/messages` and returns the reply; tool progress is pushed meanwhile over `/assistantHub` to `Clients.User`. Refusals come back as problem responses whose title names the `AssistantTurnStatus` (503 not configured, 403 not enabled, 429 daily limit, 502 provider failed).
- Harness tests use `ScriptedLanguageModel` and `InMemoryAssistantRepository` (`tests/.../TestDoubles/AssistantTestDoubles.cs`); nothing in `dotnet test` calls a real model.

## Frontend architecture

Feature-first under `lib/features/<feature>/{domain,presentation}`; `presentation` splits into `providers/`, `screens/`, `widgets/`. Cross-cutting code lives in `lib/core/` (network, routing, theme, localization, providers, widgets).

- **State** — Riverpod 3. Both hand-written providers and `riverpod_annotation`-generated ones (`*.g.dart`) are in use; regenerate with build_runner after touching an annotated provider.
- **Networking** — `DioClient` picks the base URL by platform: `10.0.2.2:5000` on Android (emulator loopback), `localhost:5000` elsewhere, both from `AppConstants`. `apiServiceProvider` layers on `AuthInterceptor`, which injects the bearer token from `authProvider` and ends the session on 401 — but **only when the refused request carried the token the session currently holds**. Each request records that token in `RequestOptions.extra`, so a 401 can be attributed to a session; a request that went out with no token, or with a previous session's, says nothing about the token held now. Logging out on any 401 meant the fetches `main.dart` starts at app start — it watches `reminderSyncProvider` and `homeWidgetSyncProvider`, which watch `eventsProvider` and `habitsProvider` — came back 401 just after the user signed in and logged them straight back out. Those two providers now wait for a token before fetching, so signing in is what makes them load. `ApiService` is one class holding every endpoint call.
- **Routing** — `go_router` in `core/routing/app_router.dart`. A global `redirect` gates on `authProvider`: loading → `/splash`, unauthenticated → `/login`, authenticated on login/splash → `AppConstants.landingRoute` (`/home`). The five main tabs (Home, Calendar, Habits, Squad, Settings) live in a `ShellRoute` with a shared nav bar, defined once in `ScaffoldWithNavBar._tabs`.
- **UI** — `shadcn_ui` (`ShadApp.router`) with `lucide_icons`. `AppTheme` builds light/dark themes from a user-selected primary color plus a Material fallback theme.
- **i18n** — hand-rolled: an `AppLocale` enum plus a static `Map<String, Map<AppLocale, String>>` in `core/localization/locale_provider.dart`, persisted to SharedPreferences. Add new user-facing strings there (en + vi) rather than inline.
- **Notifications** — `core/notifications/`: `ReminderPlanner` (per-event reminders) and `StreakNudgePlanner` (one evening nudge when a streak is about to break, `StreakAtRisk`) are pure and tested. `reminderSyncProvider` plans both and applies them in one call, because `NotificationService.applyPlan` cancels every pending notification it is not given — planned separately, the second would wipe the first.
- **Assistant** — `features/assistant/`: a full-screen chat at `/assistant` (outside the tab shell), opened by `AssistantFab` — from the shell on every tab except the calendar, which stacks a small one above its own create-event button. Consent comes first (`AssistantConsentView`, off until the user turns it on). `assistantChatProvider` holds the conversation for the session; a turn is one `POST` with its own long timeout (`AppConstants.assistantReceiveTimeoutSeconds` — the app-wide 3 s would fail every turn), and `assistantProgressProvider` listens on `/assistantHub` only while the chat is open, for "looking at your calendar…". The server's refusals arrive as `AssistantException` with an `AssistantFailure` (`assistantFailureOf` maps the status code), each worded in `AssistantLabels`. Proposals render as `AssistantProposalCard`s — create, move or delete (`AssistantProposalKind`), a delete in red and without undo — placed after the reply that explains them (`AssistantChatNotifier.placeProposals` does the same for history, where the server files them on the tool step); adding or undoing one invalidates `eventsProvider` and `habitsProvider` so every tab shows the change. Widget tests override `assistantProgressProvider` and use `FakeAssistantApi`, which creates its reply `Completer` inside the send — one made in `setUp` lives outside the test's fake-async zone and `pump` never resumes the provider.
- **Squad calendars** — `features/squad_calendar/`. `squadSessionsProvider` loads the sessions of every squad the user belongs to for the range the calendar shows (the server has already expanded series, so a `SquadSession` has no repeat rule on this side); it is kept apart from `eventsProvider`, which also feeds reminders, the home screen widgets and personal stats. The calendar draws both through one `EventDataSource` (appointments are `EventModel` or `SquadSession`; `calendarAppointments` picks them for the All / Personal / Squads filter), a squad session in its squad's colour with a badge naming the squad (`SquadCalendarStyle`, `SquadSessionCard`); it cannot be dragged, and a tap opens `SquadSessionSheet` (mark done, who has done it, edit and delete for the leader only). It slides up in the same frame as a personal event's details, `EventDetailsSheet` — both are a `DetailsSheet` of `DetailRow`s opened with `showDetailsSheet`, with their tasks in a `TaskChecklist`, and both forms add a task through `TaskFormDialog` — and every card, panel and list writes times with `formatTimeRange`, marking an end on the next day. The squad screen lists the coming week (`SquadUpcomingSection`); its leader adds events there (`SquadEventSheet`). Every change bumps `squadCalendarVersionProvider`, as does the server's `SquadCalendarUpdated` push, and everything showing a squad calendar reloads; `squadCalendarActionsProvider` is kept alive, because a widget reads it once and calls it after an await.
- **Squads** — `features/squads/`. `ActiveSquadNotifier`'s changes (approve, kick, leave, settings…) **throw** when the server refuses and leave the squad on screen as it was; screens await them and say how it went (`squad_feedback.dart`, with the server's reason from `serverMessage`) — they used to put the provider into an error state that nothing reported. Kicking and handing over the lead ask first; leaving or deleting goes back to the squad list. Pokes and reactions go both ways over the app-wide connection (`squadPokesProvider`, shown on any tab by `SquadPokeListener`), not over a squad's chat connection, which is open only while its screen is (`squadChatProvider` is auto-disposed, reconnects on its own and rejoins the squad's group). The chat screen watches the `SquadChat` interface, which tests fake. `squadLiveUpdatesProvider`, watched by the shell so it runs on every tab, reloads the squad list, the pending requests and the squad shown — quietly, keeping what is shown if the fetch fails — on `SquadChanged` and `SquadCalendarUpdated`; they were fetched only when first opened.
- **Home screen widgets** — `features/home_widget/` bridges to Kotlin app widgets in `android/app/src/main/kotlin/com/example/habit_tracker/widget/` (`TodayEventsWidget`, `UpNextWidget`).
- **Tests** — widget tests must override `apiServiceProvider` (and use `commonTestOverrides` from `test/test_utils.dart` for locale), or they will issue real HTTP calls and fail on pending timers.
- **Anything time-dependent must pin the clock.** Fixtures are fixed dates, and the code under test reads `clock.now()`, so a test that resolves a provider outside `withClock(Clock.fixed(...))` is judged against the wall clock and rots. This has broken CI twice: reminder tests that only passed before 20:00 (PR #25), and one that passed for three days and then failed on `main` when its fixtures aged into the past (PR #29). `reminder_sync_provider_test.dart`'s `settle()` is the pattern to copy; `fakeAsync` with an explicit start is the other.

## GitHub workflow skills

Project skills live in `.claude/skills/`. They target GitHub (`jessiicamaru/events-management`)
and all take flags — run them with `--dry-run` to preview, and note that anything writing to
GitHub asks for confirmation first.

| Skill | Use |
| --- | --- |
| `gh-setup` | One-time access setup: `gh` CLI or GitHub MCP server, plus the label taxonomy. Run this first — `gh` is not installed by default on this machine. |
| `gh-issues` | Browse/read the Issues tab; `--start` derives a branch name and picks up an issue. |
| `gh-pr-create` | Open a PR: base branch, description from `templates/pr-description.md`, linked issue, type/area/risk/size labels + badges, reviewers. |
| `gh-pr-review` | Fetch a PR and review it by lens; posts inline comments or a verdict only when asked. |

## Project rules

The rules that most affect day-to-day work here:

- **Never run git operations unprompted.** No auto branch/commit/push; ask before committing, and avoid fragmented commits.
- **Tests are part of the change, not a follow-up.** Every new handler/repository/widget gets tests in the same step, and modifying existing code means updating its tests in the same step. Run `dotnet test` / `flutter test` and report results before calling anything done — plus E2E for frontend work.
- **Run static analysis before declaring done** (`flutter analyze`, `dotnet build`); don't rely on hot reload to surface errors.
- **No magic numbers or strings** — extend `AppConstants` / config / enums instead.
- **Use `shadcn_ui` + `lucide_icons` only**; keep widgets small and split into reusable pieces.
- **No trial-and-error fixes.** Read the full error, trace the flow, fix all occurrences at once. When changing a widget's parameters, update every dependent test in the same pass.
- Adding a native Android plugin: verify `minSdk` compatibility and do a full cold restart.
