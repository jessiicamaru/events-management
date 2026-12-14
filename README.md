# Habit Tracker System

A multi-platform habit tracking and scheduling system powered by **Flutter** and **.NET 10 Web API**.

---

## 🌟 Key Features

- 📅 **Interactive Habit & Event Scheduling**: Create, edit, and track daily habits and scheduled events.
- 📊 **Progress Analytics**: Track habit completion rates and activity metrics.
- 🤖 **Calendar Assistant**: Answers from your own calendar and proposes sessions, moves and deletions; nothing changes until you confirm.
- 👥 **Squads**: Shared group calendar, check-ins with XP, tasks and chat.
- 🔄 **Google Calendar Sync**: Two-way sync of events.
- 🌐 **Multi-Platform Support**: Cross-platform client supporting Web, Desktop, and Mobile.

---

## 📸 Demo

Captured on an Android emulator on 3–4 December 2026. The accounts, habits and history are
**demo data** created for these captures; the assistant's replies are real, unedited model
answers on that data. Everything is indexed in [`docs/evidence/`](./docs/evidence/README.md).

<table>
<tr>
<td align="center"><img src="docs/evidence/images/02-home.png" width="200" alt="Home"><br>Home</td>
<td align="center"><img src="docs/evidence/images/05-calendar.png" width="200" alt="Calendar"><br>Calendar</td>
<td align="center"><img src="docs/evidence/images/06-habits.png" width="200" alt="Habits"><br>Habits</td>
</tr>
<tr>
<td align="center"><img src="docs/evidence/images/10-assistant-stats.png" width="200" alt="Assistant: habit statistics"><br>Assistant: habit statistics</td>
<td align="center"><img src="docs/evidence/images/11-assistant-proposal.png" width="200" alt="Assistant: schedule proposals"><br>Assistant: schedule proposals</td>
<td align="center"><img src="docs/evidence/images/15-assistant-moved.png" width="200" alt="Assistant: moving a session"><br>Assistant: moving a session</td>
</tr>
<tr>
<td align="center"><img src="docs/evidence/images/04-home-plan-vs-actual.png" width="200" alt="Planned against actual"><br>Planned against actual</td>
<td align="center"><img src="docs/evidence/images/17-squad-detail.png" width="200" alt="Squad calendar and XP"><br>Squad calendar and XP</td>
<td align="center"><img src="docs/evidence/images/19-squad-event-done.png" width="200" alt="Squad event check-in"><br>Squad event check-in</td>
</tr>
</table>

**Videos:**
[Overview](./docs/evidence/videos/01-overview.mp4) ·
[Assistant statistics](./docs/evidence/videos/02-assistant-stats.mp4) ·
[Schedule proposal](./docs/evidence/videos/03-assistant-proposal.mp4) ·
[Add to calendar](./docs/evidence/videos/04-assistant-add-to-calendar.mp4) ·
[Move a session](./docs/evidence/videos/05-assistant-move-event.mp4) ·
[Squad check-in](./docs/evidence/videos/06-squad-check-in.mp4)

---

## 🛠️ Technology Stack

| Layer | Technology | Key Patterns / Frameworks |
|---|---|---|
| **Frontend** | Flutter 3.x | Clean Architecture, Riverpod State Management |
| **Backend** | .NET 10 Web API | Clean Architecture, CQRS (`MediatR`), EF Core 10 |
| **Database** | PostgreSQL | Relational persistence with EF Core |

---

## 🚀 Quick Start (Local Development)

### 0. Start the database (Docker)

`docker-compose.yml` and `docker-compose.override.yml` together bring up the local stack:

| Service | Address | Notes |
|---|---|---|
| `postgres` | `localhost:5433` | PostgreSQL 16, database `habit-tracker`, user `postgres`, password `123456` |
| `pgadmin` | http://localhost:5050 | No login; the `habit-tracker` connection is already registered |
| `tunnel` | http://localhost:4040 (inspector) | ngrok tunnel for Google Calendar webhooks; needs `.env` |

```bash
docker compose up -d postgres pgadmin   # database only
docker compose up -d                    # database + ngrok tunnel (copy .env.example to .env first)
docker compose stop                     # stop, data kept
docker compose down -v                  # stop and delete the data
```

Ports and passwords can be changed in `.env` (`POSTGRES_PORT`, `POSTGRES_PASSWORD`, `PGADMIN_PORT`, …).
Point the backend at the container in `server/src/Web/appsettings.Development.json`
(copy `appsettings.Development.example.json`):

```
Host=localhost;Port=5433;Database=habit-tracker;Username=postgres;Password=123456
```

The database starts empty: the backend applies the migrations itself when it starts.

### Seed data

[`seed/habit-tracker-seed.sql`](./seed/habit-tracker-seed.sql) is a full dump (schema and data) of a
database with three demo accounts: six weeks of habits and events for the first, and a squad all
three belong to. Restore it into the running container:

```bash
docker exec -i habit_tracker_postgres psql -U postgres -d habit-tracker < seed/habit-tracker-seed.sql
```

PowerShell has no `<` redirection, and piping the file would re-encode its Vietnamese text, so
copy it into the container instead (works in any shell):

```bash
docker cp seed/habit-tracker-seed.sql habit_tracker_postgres:/tmp/seed.sql
docker exec habit_tracker_postgres psql -q -U postgres -d habit-tracker -f /tmp/seed.sql
```

The dump drops and recreates every table, so it can be run on an empty database or over an
existing one. **It replaces whatever the database held.** Restart the backend afterwards.

### Demo accounts

| Email | Password | Display name | What it has |
|---|---|---|---|
| `demo@example.com` | `Demo!e018e637139a` | Minh Anh | Habits, events and history; leader of the squad "Nhóm IELTS 7.0" |
| `demo2@example.com` | `Demo!e018e637139a` | Quốc Huy | Member of the squad |
| `demo3@example.com` | `Demo!e018e637139a` | Thu Hà | Member of the squad |

The history runs from 2 November to 14 December 2026, the day the dump was taken, so streaks
counted from "today" shorten as time passes.


### 1. Start Backend .NET Service
```bash
cd server
dotnet run --project src/Web/
```

### 2. Start Flutter App
```bash
cd apps
flutter pub get
flutter run
```

---

## 📚 Documentation

Detailed system documentation is located in the [`docs/`](./docs) directory:

- 📐 **[PRD 01: Product Vision & Architecture Specs](./docs/PRD_PRODUCT_AND_ARCHITECTURE.md)**
- 📦 **[PRD 02: Execution & Packaging Guide](./docs/PRD_EXECUTION_AND_PACKAGING.md)**
- 🎬 **[Demo evidence](./docs/evidence/README.md)**

---

## 🤝 Development & Credits

Built by [@jessiicamaru](https://github.com/jessiicamaru), with
[Claude Code](https://claude.com/claude-code) (Anthropic) as an AI pair programmer.

The division of work: product decisions, feature scope and every merge are the author's;
Claude Code contributed implementation, tests, documentation and code review, and appears
as `Co-Authored-By` on the commits it worked on. The repository conventions it follows —
build commands, architecture and the traps worth knowing — are in
[`CLAUDE.md`](./CLAUDE.md), and the GitHub workflow skills it uses live in
[`.claude/skills/`](./.claude/skills).

---

## 📄 License

MIT License
