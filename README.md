# FieldOps

FieldOps is an Android-first app for managing field work. A manager assigns tasks to a team and follows their progress. Employees update their tasks from the field and report problems they find.

The repository holds both parts of the system: a **Flutter app** and the **NestJS + PostgreSQL API** it talks to.

| Role | What they do |
| --- | --- |
| **Manager** | Sees the whole team's tasks and issues, checks the dashboard, acknowledges issues, assigns someone to fix them and resolves them |
| **Employee** | Sees their own tasks, updates status with notes, reports issues, resolves issues assigned to them |

## Contents

- [Status](#status)
- [Tech stack](#tech-stack)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [Flutter app](#flutter-app)
- [NestJS API](#nestjs-api)
- [Tests and checks](#tests-and-checks)
- [More documentation](#more-documentation)

## Status

Everything is done except notifications and deadline reminders, which are ongoing.

| Feature | Status |
| --- | --- |
| Register, login, logout, role-based access | Done |
| Refresh tokens | Done |
| Manager and employee dashboards | Done |
| Task list, search and filter | Done |
| Task detail, status updates, activity timeline | Done |
| Create, edit and cancel tasks | Done |
| Report, view, assign and resolve issues | Done |
| Team list and employee profiles | Done |
| Photos and other attachments | Done |
| GPS location and map | Ongoing |
| Notifications and deadline reminders | Ongoing |

## Tech stack

**App** (`app/fieldops/`)

| Purpose | Package |
| --- | --- |
| Framework | Flutter 3.50, Dart 3.14, Material 3 |
| State management | `flutter_riverpod` (Riverpod 3) |
| Navigation | `go_router` |
| HTTP client | `dio` |
| Token storage | `flutter_secure_storage` |
| Charts | `fl_chart` |

**API** (`api/`)

| Purpose | Package |
| --- | --- |
| Framework | NestJS 12, TypeScript, Node.js |
| Database | PostgreSQL 18 in Docker |
| ORM and migrations | Drizzle ORM, `drizzle-kit` |
| Authentication | `@nestjs/jwt`, `bcrypt` |
| Validation | `class-validator`, `class-transformer` |
| Testing and linting | Vitest, Supertest, oxlint, Prettier |

## Project structure

```text
FieldOps/
├── app/fieldops/            Flutter app
│   ├── env/dev.json         API address for development
│   ├── lib/
│   │   ├── core/            network, router, theme, shared widgets
│   │   └── features/        auth, deshboard, tasks, issues, team, profile
│   └── test/
└── api/                     NestJS API
    ├── docker-compose.yaml  PostgreSQL
    ├── drizzle/             SQL migrations
    └── src/
        ├── auth/  users/  tasks/  issues/  dashboard/
        ├── common/          pagination, validation, request logging
        ├── db/              schema, connection, seed script
        └── demo/            demo data
```

## Getting started

You need Flutter 3.50 or later, Node.js 24, Docker, and an Android emulator or phone.

### 1. Configure the API

Create `api/.env`. Git ignores this file, so your secrets stay on your machine.

```ini
NODE_ENV=development
PORT=3000

DB_USER=fieldops
DB_PASSWORD=change-me
DB_NAME=fieldops
DB_PORT=5432
DATABASE_URL=postgresql://fieldops:change-me@localhost:5432/fieldops

# At least 32 characters
JWT_SECRET=

# Where uploaded photos are saved. Use / in the path, also on Windows.
UPLOAD_DIR=C:/path/to/FieldOps/uploads
```

`DATABASE_URL` must use the same user, password, port and database name as the `DB_` values. Generate a `JWT_SECRET` with:

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

### 2. Start the API

```bash
cd api
npm install
docker compose up -d      # start PostgreSQL
npm run db:migrate        # create the tables
npm run db:seed           # load demo data
npm run start:dev         # http://localhost:3000
```

> `db:seed` deletes all existing users, tasks and issues first. Only run it on a local development database.

### 3. Run the app

`env/dev.json` points the app at `http://localhost:3000`. On an Android emulator or phone, `adb reverse` forwards that address to your computer:

```bash
cd app/fieldops
flutter pub get
adb reverse tcp:3000 tcp:3000
flutter run --dart-define-from-file=env/dev.json
```

To run in Chrome, skip `adb reverse` and add `-d chrome`.

### Demo accounts

The seed creates 5 users, 100 tasks and 39 issues. Every demo account uses the password `fieldops123`.

| Role | Email |
| --- | --- |
| Manager | `manager@fieldops.test` |
| Employee | `rahim@fieldops.test`, `sara@fieldops.test`, `tom@fieldops.test`, `lina@fieldops.test` |

Accounts created in the app are always employees.

## Flutter app

### Architecture

The code is organised by feature. The main features are split into these parts:

| Part | Responsibility |
| --- | --- |
| `domain/` | Models and enums, with JSON conversion |
| `data/` | Repositories, which call the API through Dio |
| `presentation/` | Riverpod providers and controllers |
| Feature root | Screens and dialogs |

Data flows in one direction:

```text
Screen → Riverpod provider → Repository → Dio → API
```

- Repositories turn every network failure into an `AppException` with a message that can be shown to the user. Screens never handle Dio errors themselves.
- One shared Dio instance adds the access token to each request.
- The router listens to the login state. Logged-out users go to `/login`, and each role stays in its own section.

### Screens

Each role has its own bottom navigation bar, and every tab keeps its state when you switch.

| Role | Tab | Route |
| --- | --- | --- |
| Everyone | Login, Register | `/login`, `/register` |
| Employee | Home | `/employee/home` |
| Employee | Tasks | `/employee/tasks`, `/employee/tasks/:id` |
| Employee | Issues | `/employee/issues`, `/employee/issues/new`, `/employee/issues/:id` |
| Employee | Profile | `/employee/profile` |
| Manager | Dashboard | `/manager/dashboard` |
| Manager | Tasks | `/manager/tasks` |
| Manager | Issues | `/manager/issues`, `/manager/issues/:id` |
| Manager | Team | `/manager/team` |

### Design

The app uses Material 3 with the seed colour `#1565C0`. It has light and dark themes and follows the phone's setting. Cards are flat, with a thin border and 12 px corners.

Colours carry the same meaning on every screen:

| Meaning | Colours |
| --- | --- |
| Task priority | Low grey, Medium blue, High orange, Urgent red |
| Task status | Pending amber, In progress blue, Completed green, Cancelled grey |
| Issue severity | Low grey, Medium orange, High red |
| Issue status | Open red, Acknowledged amber, Resolved green |

Unfinished tasks past their deadline also get a red **OVERDUE** badge. Shared widgets such as `TaskCard`, `IssueCard`, `StatCard` and the status chips are in `lib/core/widgets/`.

## NestJS API

### Authentication

- Login and register return an access token (valid for 15 minutes), a refresh token (7 days) and the user.
- Every route needs `Authorization: Bearer <access token>` unless it is marked public below.
- Each refresh token works once. If a used token comes back, the API logs that user out on all devices.
- Passwords are hashed with bcrypt. Refresh tokens are stored only as hashes.

### Endpoints

| Method | Path | Who | Purpose |
| --- | --- | --- | --- |
| POST | `/auth/register` | Public | Create an employee account and log in |
| POST | `/auth/login` | Public | Log in |
| POST | `/auth/refresh` | Public | Exchange a refresh token for a new pair |
| POST | `/auth/logout` | Any | Revoke the refresh token |
| GET | `/auth/me` | Any | The logged-in user |
| GET | `/users` | Manager | List employees |
| GET | `/users/:id` | Manager | Employee profile with task counts |
| GET | `/tasks` | Any | List tasks |
| GET | `/tasks/:id` | Any | Task detail |
| GET | `/tasks/:id/activity` | Any | Status history |
| POST | `/tasks` | Manager | Create and assign a task |
| PATCH | `/tasks/:id` | Manager | Edit or reassign a task |
| DELETE | `/tasks/:id` | Manager | Cancel a task (the record is kept) |
| PATCH | `/tasks/:id/status` | Assignee | Change the status or add a note |
| GET | `/issues` | Any | List issues |
| GET | `/issues/:id` | Any | Issue detail |
| POST | `/issues` | Any | Report an issue |
| PATCH | `/issues/:id` | See below | Edit, assign, acknowledge or resolve |
| DELETE | `/issues/:id` | Manager | Delete an issue permanently |
| GET | `/dashboard/manager` | Manager | Counts, overdue tasks, tasks that need attention |
| GET | `/dashboard/employee` | Employee | Own counts, due today, next deadlines |

The server enforces these access rules:

- Employees can only read tasks assigned to them, and issues they reported or are assigned to.
- Only managers can acknowledge or assign an issue. A manager or the assignee can resolve it.
- Employees can only edit the details of issues they reported.

### Lists, filters and errors

List endpoints share the same query parameters and response shape:

```text
GET /tasks?status=PENDING,IN_PROGRESS&priority=HIGH&search=pump&sort=dueAt:asc&page=1&limit=20
```

```json
{
  "data": [],
  "meta": { "page": 1, "limit": 20, "total": 0, "totalPages": 0 }
}
```

| Endpoint | Filters | Sort fields |
| --- | --- | --- |
| `/tasks` | `status`, `priority`, `assigneeId`, `dueBefore`, `search` | `dueAt`, `createdAt`, `updatedAt`, `priority`, `title` |
| `/issues` | `status`, `category`, `severity`, `reportedById`, `assigneeId`, `search` | `createdAt`, `updatedAt`, `severity`, `title` |
| `/users` | `search` | `name`, `lastSeenAt`, `createdAt` |

`limit` defaults to 20 and is capped at 50. Errors use NestJS's standard format:

```json
{ "statusCode": 400, "message": "page must be a positive integer", "error": "Bad Request" }
```

### Database

| Table | Contents |
| --- | --- |
| `users` | Accounts, roles and last known location |
| `refresh_tokens` | Hashed refresh tokens |
| `tasks` | Tasks with priority, deadline, location and assignee |
| `task_activities` | One row per status change or note |
| `issues` | Reported issues, with an optional linked task and assignee |
| `device_tokens` | Phones that receive a user's push notifications (ongoing) |
| `notifications` | Each user's in-app inbox, with read and unread messages (ongoing) |

The schema is in `api/src/db/schema.ts`. After changing it, run `npm run db:generate` to write a migration and `npm run db:migrate` to apply it. `npm run db:studio` opens a database browser.

## Tests and checks

```bash
# App, from app/fieldops/
flutter analyze
flutter test

# API, from api/
npm test
npm run test:e2e          # needs api/.env
npm run lint
```

## More documentation

- [Project plan](<FieldOps — 50-Hour Flutter Project Plan.md>): full specification, data model and roadmap
- [UI build guide](UI_BUILD_GUIDE.md): design tokens, wireframes and build order
