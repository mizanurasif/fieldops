# 

FieldOps — 50-Hour Flutter Project Plan

Dec 6, 2026 · @Tahmina

## Overview

FieldOps is an Android-first Flutter app with its own NestJS + PostgreSQL API. It fits in 50 hours with Claude Code and uses only free, open-source tools. A manager assigns and tracks field work for about 20 employees; employees receive tasks, update progress, and report problems with photos and location.


| Role     | What they can do                                                                                                                                                                         |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Manager  | Create projects, and in Projects create and assign tasks, set priority and deadline, monitor progress, review reported issues, see where employees last checked in, view team statistics |
| Employee | See assigned tasks, update status, add notes and photos, report issues with photo and GPS location, receive notifications                                                                |

### How the plan serves your three goals

- **Finish in 50 hours:** every phase has a fixed hour budget. Anything outside the MVP is parked in Stretch goals.
- **Learn Flutter:** you write the Flutter screens and state logic yourself, with Claude Code explaining and reviewing. Claude Code generates most of the backend boilerplate, since the backend is not your learning target.
- **Portfolio:** layered architecture, tests, CI, Swagger API docs, a seeded demo, and a README with screenshots and a demo video.

### Scope decisions

- **Android first.** iOS push notifications need the paid Apple Developer Program, which breaks the no-paid-services rule. The code stays cross-platform, so iOS can come later.
- **Own backend instead of Firebase or Supabase.** It satisfies the JWT requirement and shows full-stack skill. Firebase is used only for push delivery (FCM), which is free.
- **Location is captured at events, not tracked continuously.** The app records GPS on check-in, status change and issue report. Background tracking costs battery, needs extra permissions and Play Store justification, and would eat 8+ hours.
- **No WebSockets.** Push notifications plus pull-to-refresh keep data fresh with far less work.
- **Realistic seed data.** 1 manager, 20 employees and about 100 tasks, so dashboards and pagination look real in screenshots.

## Tech stack

Every item below is free and open source, and each one is a common choice in production Flutter and Node.js teams. Install packages with `flutter pub add <name>` or `npm i <name>` to get the current version rather than pinning versions from this plan.

### Flutter app


| Concern             | Package                                                                      | Why this one                                                                      |
| ------------------- | ---------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| SDK                 | Flutter 3.50 stable (Nov 2026) + Dart                                        | Latest stable at time of writing                                                  |
| State management    | `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator` (Riverpod 3) | Most-used modern option; async state, caching and testable providers              |
| Routing             | `go_router`                                                                  | Official Flutter team package; redirects handle login and role guards             |
| HTTP client         | `dio` + `pretty_dio_logger` (debug only)                                     | Interceptors attach JWT and refresh tokens automatically                          |
| Models              | `freezed`, `json_serializable`, `build_runner`                               | Immutable models,`copyWith`, JSON parsing with no hand-written code               |
| Token storage       | `flutter_secure_storage`                                                     | Stores tokens in Android Keystore-backed encrypted storage                        |
| Camera and photos   | `image_picker`                                                               | Camera and gallery in one API;`maxWidth` and `imageQuality` shrink uploads        |
| Attachments         | `file_picker`                                                                | PDFs and other files on issue reports                                             |
| Location            | `geolocator`, `geocoding`                                                    | GPS coordinates plus a readable address from the device's own geocoder            |
| Maps                | `flutter_map` + OpenStreetMap tiles                                          | No API key and no billing account, unlike Google Maps                             |
| Push                | `firebase_core`, `firebase_messaging`                                        | FCM delivery is free                                                              |
| Local notifications | `flutter_local_notifications`                                                | Shows push messages while the app is open; schedules on-device deadline reminders |
| Pagination          | `infinite_scroll_pagination`                                                 | Handles page loading, errors and empty states for long lists                      |
| Charts              | `fl_chart`                                                                   | Pie and bar charts on dashboards                                                  |
| Images              | `cached_network_image`                                                       | Caches task and issue photos                                                      |
| Formatting          | `intl`                                                                       | Dates, deadlines, relative times                                                  |
| Config              | `--dart-define-from-file=env/dev.json`                                       | Built into Flutter; no extra package for API URLs                                 |
| Testing             | `flutter_test`, `mocktail`, `integration_test`                               | Unit, widget and end-to-end tests                                                 |
| Lints               | `very_good_analysis`                                                         | Strict lint rules that keep code portfolio-clean                                  |

### Backend


| Concern               | Choice                                        | Why this one                                                                                   |
| --------------------- | --------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Runtime and framework | Node.js LTS + NestJS (TypeScript)             | Modules, dependency injection and guards make role-based access clean; widely used in industry |
| Database              | PostgreSQL in Docker                          | The default relational database for business apps                                              |
| ORM and migrations    | Drizzle ORM +`drizzle-kit`, `@nestjs/drizzle` | Type-safe SQL-like queries from a TypeScript schema, no codegen step, plain SQL migrations     |
| Auth                  | `@nestjs/jwt`, `bcrypt`                       | Short-lived access token + rotating refresh token; bcrypt password hashing                     |
| Validation            | `class-validator`, `class-transformer`        | Rejects bad input at the API edge                                                              |
| API docs              | `@nestjs/swagger`                             | Live interactive docs at`/docs`, a strong portfolio signal                                     |
| File uploads          | Multer (built into Nest) to a Docker volume   | Simple and free; swap for any S3-compatible store later                                        |
| Scheduled jobs        | `@nestjs/schedule`                            | Cron job for deadline reminders                                                                |
| Push sending          | `firebase-admin`                              | Sends FCM messages to device tokens                                                            |
| Security              | `@nestjs/throttler`, `helmet`, CORS config    | Rate-limits login, sets safe headers                                                           |
| Testing               | Jest + Supertest                              | Unit and HTTP end-to-end tests                                                                 |

### Tooling and hosting ( After Development)

- **Local:** Docker Compose runs Postgres and the API with one command. The Android emulator reaches it at `10.0.2.2`.
- **CI:** GitHub Actions, free for public repositories. It runs `flutter analyze`, `flutter test`, backend tests, and builds a release APK.
- **Optional free deployment:** Neon for Postgres and Render's free web service for the API. Render's free tier sleeps when idle, so the first request is slow; its free Postgres expires, so use Neon instead. Uploaded photos on a free host's disk are lost on redeploy, so the demo video should be recorded locally. Check each provider's current free-tier terms before deploying.

## Architecture

The app uses a feature-first folder structure with three thin layers per feature, and widgets never call the network directly. One Git repository holds both the Flutter app and the API, so a reviewer sees the whole system in one place.

&#91;embedded content: FieldOps system architecture · app, API, data and free services\]

The app calls only your API and the free map tile server; Firebase only carries push messages back to the phone.

### Repository layout

```text
fieldops/
├── app/                         # Flutter
│   └── lib/
│       ├── main.dart
│       ├── app.dart             # MaterialApp.router + theme
│       ├── core/
│       │   ├── network/         # dio_client, auth_interceptor, api_exception
│       │   ├── storage/         # token_storage (secure storage wrapper)
│       │   ├── router/          # go_router + role redirects
│       │   ├── notifications/   # push_service, local_notifications
│       │   ├── theme/
│       │   └── widgets/         # empty/error/loading states, priority chip, status badge
│       └── features/
│           ├── auth/            # data/ domain/ presentation/
│           ├── dashboard/
│           ├── tasks/
│           ├── issues/
│           ├── notifications/
│           ├── team/            # employee list + map
│           └── profile/
├── api/                         # NestJS
│   ├── src/                     # auth, users, tasks, issues, uploads,
│   │                            # notifications, dashboard modules
│   │   └── db/                  # schema.ts (Drizzle tables), database.ts, seed.ts
│   ├── drizzle/                 # SQL migrations from drizzle-kit
│   └── drizzle.config.ts
├── docker-compose.yml
└── .github/workflows/ci.yml
```

### Layers inside each feature

- **Presentation:** screens, widgets and Riverpod `AsyncNotifier` controllers. Widgets read providers and call controller methods only.
- **Domain:** `freezed` models and enums (`Task`, `Issue`, `TaskStatus`, `Priority`, `Role`). Separate use-case classes are skipped to protect the 50-hour budget.
- **Data:** repositories that wrap Dio, map JSON to models, and turn `DioException` into a readable `AppException`.

### Authentication flow

1. `POST /auth/login` returns an access token (15 minutes), a refresh token (7 days) and the user with their role.
2. Both tokens go into `flutter_secure_storage`; the user goes into `authControllerProvider`.
3. A Dio interceptor adds `Authorization: Bearer <access>` to every request.
4. On a 401, the interceptor calls `/auth/refresh` once, with a lock so parallel requests don't refresh twice, then retries the original request. If refresh fails, it clears storage and the router sends the user to login.
5. `go_router`'s `redirect` sends logged-out users to `/login`, managers to `/manager/...` and employees to `/employee/...`.
6. The server enforces roles with `JwtAuthGuard` and a `RolesGuard` plus `@Roles('MANAGER')`. Hiding buttons in the app is only UX; the API is the real gate.
7. On app start, a splash screen reads stored tokens and calls `/auth/me` before choosing a route.
8. Logout revokes the refresh token on the server and deletes the device's FCM token.

## Data model and API

Eight PostgreSQL tables and 24 REST endpoints cover every feature. All IDs are UUIDs, all timestamps are UTC ISO 8601, and every list endpoint shares one pagination format.

### Tables (Drizzle schema)


| Model          | Key columns                                                                                                                                | Notes                                                      |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------- |
| `User`         | id, name, email (unique), passwordHash, role, phone, avatarUrl, lastLat, lastLng, lastSeenAt, isActive                                     | `role` enum: `MANAGER`, `EMPLOYEE`                         |
| `RefreshToken` | id, userId, tokenHash, expiresAt, revokedAt                                                                                                | Store a hash, never the raw token; rotate on every refresh |
| `DeviceToken`  | id, userId, fcmToken (unique), platform, updatedAt                                                                                         | One row per phone; deleted on logout                       |
| `Task`         | id, title, description, status, priority, dueAt, locationName, lat, lng, assigneeId, createdById, completedAt, reminded24hAt, reminded1hAt | Indexes on (assigneeId, status) and dueAt                  |
| `TaskActivity` | id, taskId, userId, fromStatus, toStatus, note, lat, lng, createdAt                                                                        | Feeds the "recent activity" list and the check-in location |
| `Issue`        | id, title, description, category, severity, status, lat, lng, address, taskId (optional), reportedById, assigneeId (optional), resolvedById                       | Can link to a task or stand alone                          |
| `Attachment`   | id, url, mimeType, sizeBytes, taskId or issueId, uploadedById                                                                              | Photos and files for tasks and issues                      |
| `Notification` | id, userId, type, title, body, data (JSON), readAt, createdAt                                                                              | In-app inbox; mirrors every push sent                      |

**Enums**

- `TaskStatus`: `PENDING`, `IN_PROGRESS`, `COMPLETED`, `CANCELLED`
- `Priority`: `LOW`, `MEDIUM`, `HIGH`, `URGENT`
- `IssueCategory`: `SAFETY`, `EQUIPMENT`, `ACCESS`, `CUSTOMER`, `OTHER`
- `IssueSeverity`: `LOW`, `MEDIUM`, `HIGH`
- `IssueStatus`: `OPEN`, `ACKNOWLEDGED`, `RESOLVED`
- `NotificationType`: `TASK_ASSIGNED`, `DEADLINE_SOON`, `STATUS_CHANGED`, `ISSUE_REPORTED`, `ISSUE_UPDATED`

### Endpoints


| Method | Path                      | Who      | Purpose                                                                          |
| ------ | ------------------------- | -------- | -------------------------------------------------------------------------------- |
| POST   | `/auth/register`          | Public   | Create an employee account                                                       |
| POST   | `/auth/login`             | Public   | Returns access token, refresh token, user                                        |
| POST   | `/auth/refresh`           | Public   | Rotates the refresh token, returns a new pair                                    |
| POST   | `/auth/logout`            | Any      | Revokes the refresh token                                                        |
| GET    | `/auth/me`                | Any      | Current user and role                                                            |
| GET    | `/users`                  | Manager  | Employees with search and pagination, including last location                    |
| GET    | `/users/:id`              | Manager  | Employee profile with task counts                                                |
| POST   | `/users/me/device-token`  | Any      | Registers the FCM token                                                          |
| GET    | `/tasks`                  | Any      | Managers see all tasks; employees see only their own (filtered on the server)    |
| GET    | `/tasks/:id`              | Any      | Task detail with attachments                                                     |
| POST   | `/tasks`                  | Manager  | Create and assign; sends`TASK_ASSIGNED` push                                     |
| PATCH  | `/tasks/:id`              | Manager  | Edit, reassign, change priority or deadline                                      |
| DELETE | `/tasks/:id`              | Manager  | Sets status to`CANCELLED` (soft delete)                                          |
| PATCH  | `/tasks/:id/status`       | Assignee | Body: status, note, lat, lng; logs activity, notifies the manager                |
| GET    | `/tasks/:id/activity`     | Any      | Status history timeline                                                          |
| GET    | `/issues`                 | Any      | Managers see all; employees see those they reported or are assigned to                                        |
| POST   | `/issues`                 | Any      | Report a problem; sends`ISSUE_REPORTED` to managers                              |
| PATCH  | `/issues/:id/status`      | Manager  | Acknowledge or resolve; notifies the reporter                                    |
| POST   | `/uploads`                | Any      | Multipart file with taskId or issueId; returns an attachment                     |
| GET    | `/notifications`          | Any      | Paginated inbox with unread count                                                |
| PATCH  | `/notifications/:id/read` | Any      | Mark one as read                                                                 |
| PATCH  | `/notifications/read-all` | Any      | Mark all as read                                                                 |
| GET    | `/dashboard/manager`      | Manager  | Counts by status and priority, overdue count, 7-day completions, recent activity |
| GET    | `/dashboard/employee`     | Employee | My counts, due today, next 3 deadlines, recent activity                          |
|        |                           |          |                                                                                  |
|        |                           |          |                                                                                  |

### Shared conventions

- **Pagination:** `?page=1&limit=20` (maximum 50). Response: `{ "data": [...], "meta": { "page", "limit", "total", "totalPages" } }`. Offset pagination is simplest to learn; cursor pagination is a stretch goal.
- **Filters and search:** `?status=PENDING,IN_PROGRESS&priority=HIGH&assigneeId=...&dueBefore=...&search=pump&sort=dueAt:asc`. Search is a case-insensitive match on title and description.
- **Errors:** `{ "statusCode": 400, "message": "...", "error": "Bad Request" }`, NestJS's default shape, mapped to `AppException` in the app.
- **Uploads:** JPEG or PNG up to 5 MB and PDF up to 10 MB; the app resizes photos to 1600 px wide before upload.
- **List items:** full records without server-only fields (such as `passwordHash`, `reminded24hAt`, `reminded1hAt`), with related users nested as `{ id, name }`. The app computes derived flags such as "Overdue" (`dueAt < now` and status `PENDING` or `IN_PROGRESS`). One item of `GET /tasks`:

```json
{
  "id": "uuid",
  "title": "Fix water pump",
  "description": "The main pump at the north station…",
  "status": "IN_PROGRESS",
  "priority": "URGENT",
  "dueAt": "2026-12-16T09:00:00.000Z",
  "locationName": "Mirpur 10",
  "lat": 23.8069,
  "lng": 90.3687,
  "assigneeId": "uuid",
  "assignee": { "id": "uuid", "name": "Rahim Uddin" },
  "createdById": "uuid",
  "completedAt": null,
  "createdAt": "2026-12-15T08:00:00.000Z",
  "updatedAt": "2026-12-16T04:02:00.000Z"
}
```

## Feature specs

The app has about 18 screens across both roles. Each feature below lists its screens and the checks that mean it is done; test them on a real Android phone as well as the emulator.

### 1. Authentication

**Screens:** Splash, Login, Register, Profile.

**Done when:**

- Email and password fields validate inline before any request is sent.
- A wrong password shows the server's message, not a crash or raw error.
- Closing and reopening the app keeps the user logged in.
- An expired access token refreshes silently; the user never notices.
- Logout returns to Login, and the back button cannot return to the app.
- An employee cannot reach a manager screen, even by deep link, and the API returns 403 if they try.
- Registration creates an `EMPLOYEE`. The manager account comes from the seed script, which matches how real companies provision managers.

### 2. Dashboards

**Manager dashboard:** four stat cards (Pending, In progress, Completed this week, Overdue), a pie chart of tasks by status, a bar chart by priority, a "Needs attention" list of urgent and overdue tasks, an open-issues badge, and the 10 latest activities.

**Employee dashboard:** a greeting, today's task count, the next 3 deadlines with a countdown, personal stat cards, recent activity, and a large "Report issue" button.

**Priority indicators** are a coloured chip plus a coloured left border on each task card: Urgent red, High orange, Medium blue, Low grey. Overdue tasks get a red "Overdue" badge.

**Done when:** pull-to-refresh reloads everything, loading shows skeletons, and a failed request shows a retry button.

### 3. Task management

**Screens:** Task list (both roles), Task detail, Create/Edit task (manager), Assignee picker (manager), Status update sheet (employee).

**Done when:**

- The list loads 20 tasks per page with infinite scroll.
- Search waits 400 ms after typing stops before calling the API.
- Filter chips for status and priority, plus sort by deadline, combine with search, and survive navigating away and back.
- Empty, error and end-of-list states all have their own widget.
- A manager creates a task with title, description, priority, deadline (date and time pickers), assignee, and a location name with optional coordinates.
- An employee moves a task `PENDING` → `IN_PROGRESS` → `COMPLETED`; the app captures GPS with each change and asks for an optional note and photo on completion.
- Task detail shows the attachment gallery and the activity timeline.

### 4. Issue reporting

**Screens:** Report issue form, My issues list, Issue detail, and a manager Issues inbox.

**Done when:**

- The employee can take up to 3 photos with the camera or pick from the gallery, and attach a PDF.
- Category and severity are dropdowns; the description needs at least 10 characters.
- Location fills in automatically as coordinates plus a readable address, and the user can edit the address.
- The issue can optionally link to one of the employee's tasks.
- An upload progress bar shows while files are sent.
- If camera or location permission is denied, the app explains why it needs it and offers a button to open settings.
- A manager can acknowledge or resolve an issue, and the reporter is notified.

### 5. Notifications


| Event                              | Who receives it        | Trigger                                                                      |
| ---------------------------------- | ---------------------- | ---------------------------------------------------------------------------- |
| New task assigned                  | Assignee               | `POST /tasks` or reassignment                                                |
| Deadline in 24 hours and in 1 hour | Assignee               | Cron job every 10 minutes;`reminded24hAt` and `reminded1hAt` stop duplicates |
| Task status changed                | Manager who created it | `PATCH /tasks/:id/status`                                                    |
| Issue reported                     | All managers           | `POST /issues`                                                               |
| Issue acknowledged or resolved     | Reporter               | `PATCH /issues/:id/status`                                                   |

**Done when:**

- Notifications arrive with the app open, in the background, and fully closed.
- In the foreground, `flutter_local_notifications` shows the message as a banner.
- Tapping a notification opens the right task or issue through a `go_router` route built from the message's data payload.
- A bell icon shows the unread count and opens the inbox, where items can be marked read.
- On Android 13 and newer, the app asks for notification permission after login, not on first launch.

### 6. Team and location (manager)

**Screens:** Team list (each employee's active task count and last-seen time) and a Map tab.

**Done when:**

- The map shows each employee's last check-in and each open task's location, with task markers coloured by priority.
- Tapping a marker opens a bottom sheet with details and a link to the task or employee.
- The OpenStreetMap attribution is visible on the map, as its tile usage policy requires.

## 50-hour roadmap

Ten phases add up to exactly 50 hours, with the backend finished first so every Flutter screen talks to a real API. At 2.5 hours a day that is 20 working days; at 10 hours a weekend it is 5 weekends. Tick items off here as you go.

&#91;embedded content: FieldOps build timeline · 10 phases, 50 hours\]

Task management and the backend are the two biggest phases at 9 hours each; notifications and the map come late because they depend on everything before them.

If a phase runs over by more than 30 minutes, cut from its last checklist item rather than borrowing from Phase 9, because testing and the README are what make it a portfolio piece.

### Phase 0 — Setup and warm-up (3 h)

- [ ]  Install Flutter, Android Studio and an emulator; run `flutter doctor` until it is clean
- [ ]  Install Node.js LTS, Docker Desktop and the Claude Code CLI
- [ ]  Create the `fieldops` Git repository with `app/` and `api/` folders and push it to GitHub
- [ ]  Write `CLAUDE.md` (see the Claude Code section)
- [ ]  Create a Firebase project on the free plan and register the Android app for FCM

**You learn:** the Flutter toolchain, project anatomy, hot reload.

### Phase 1 — Backend API (9 h)

- [ ]  Docker Compose with Postgres; NestJS project; Drizzle schema with all 8 tables; first migration
- [ ]  Auth module: register, login, refresh rotation, logout, `/auth/me`, guards and `@Roles`
- [ ]  Tasks module with pagination, filters, search, status endpoint and activity log
- [ ]  Issues, uploads, notifications and dashboard modules
- [ ]  FCM sending service and the deadline-reminder cron job
- [ ]  Seed script: 1 manager, 20 employees, about 100 tasks, 15 issues, all with real coordinates in your own city
- [ ]  Swagger at `/docs`; e2e tests for login and task permissions

**You learn:** what a REST contract looks like, which makes every later Flutter phase easier.

### Phase 2 — Flutter foundation (5 h)

- [ ]  Add packages; configure `very_good_analysis` and `build_runner`
- [ ]  Material 3 theme with light and dark modes, colour tokens for priority and status
- [ ]  Dio client, error mapping to `AppException`, token storage wrapper
- [ ]  `go_router` skeleton with placeholder screens for both roles and a bottom navigation shell
- [ ]  Shared widgets: loading skeleton, empty state, error with retry, priority chip, status badge

**You learn:** widget tree, `StatelessWidget` vs `StatefulWidget`, theming, `ProviderScope`, first providers, code generation.

### Phase 3 — Authentication in the app (4 h)

- [ ]  Freezed `User` and auth DTOs; `AuthRepository`
- [ ]  `AuthController` as an `AsyncNotifier`; splash with `/auth/me` check
- [ ]  Login and Register screens with `Form` validation
- [ ]  Auth interceptor with single-flight refresh; router redirects by role

**You learn:** forms and validation, async state (`AsyncValue`), interceptors, navigation guards.

### Phase 4 — Task management (9 h)

- [ ]  Freezed `Task`, `TaskActivity`, `Paginated<T>` models; `TaskRepository`
- [ ]  Task list with `infinite_scroll_pagination`, debounced search, filter chips, sort
- [ ]  Task detail with attachments gallery and activity timeline
- [ ]  Create/Edit form with date-time pickers and searchable assignee picker (manager)
- [ ]  Status update bottom sheet with GPS capture, note and photo (employee)
- [ ]  Invalidate the list and dashboard providers after any change

**You learn:** `ListView.builder`, family providers, provider invalidation, bottom sheets, pickers, passing route parameters.

### Phase 5 — Dashboards (5 h)

- [ ]  Manager dashboard: stat cards, `fl_chart` pie and bar charts, needs-attention list, activity feed
- [ ]  Employee dashboard: today, next deadlines with countdown, quick report button
- [ ]  Pull-to-refresh and skeleton loading on both

**You learn:** layout (`Row`, `Column`, `GridView`, slivers), responsive sizing, `RefreshIndicator`, combining providers.

### Phase 6 — Issue reporting (5 h)

- [ ]  Android permissions for camera and location in the manifest; runtime permission handling
- [ ]  Report form with `image_picker` (camera and gallery, up to 3), `file_picker`, category and severity
- [ ]  `geolocator` position and `geocoding` address, editable
- [ ]  Multipart upload with Dio progress callback
- [ ]  My issues list, issue detail, manager inbox with acknowledge and resolve

**You learn:** platform plugins, permissions, `FormData` uploads, working with files and images.

### Phase 7 — Notifications (4 h)

- [ ]  `firebase_messaging` setup, token registration after login, token removal on logout
- [ ]  Foreground banners with `flutter_local_notifications`; background handler
- [ ]  Tap-to-open routing for all three app states
- [ ]  Notification inbox with unread badge

**You learn:** app lifecycle, background isolates, deep linking with `go_router`.

### Phase 8 — Team and map (2 h)

- [ ]  Team list screen
- [ ]  `flutter_map` with employee and task markers, bottom-sheet details, OSM attribution

**You learn:** third-party map widgets, markers, overlays.

### Phase 9 — Test, polish, ship (4 h)

- [ ]  Unit tests for repositories and controllers with `mocktail`; widget tests for login and task list
- [ ]  One `integration_test` flow: log in, open a task, mark it done
- [ ]  GitHub Actions CI: analyze, test, build release APK
- [ ]  App icon and splash with `flutter_launcher_icons` and `flutter_native_splash`
- [ ]  README with screenshots, architecture diagram, setup steps, demo login; a 2-minute demo video; APK on GitHub Releases

**You learn:** testing pyramid in Flutter, release builds, signing an APK.

## Working with Claude Code

Use Claude Code as a pair programmer that explains, not an autopilot: let it generate the backend and boilerplate, and write the Flutter screens yourself first. If Claude Code writes every widget, you finish in 50 hours but learn little Flutter.


| Work                                              | Who writes it                                                               | Why                                                        |
| ------------------------------------------------- | --------------------------------------------------------------------------- | ---------------------------------------------------------- |
| Backend modules, Drizzle schema, seed, Docker, CI | Claude Code generates; you review                                           | Not your learning target, and it is the biggest time saver |
| Freezed models, repositories, Dio setup           | Claude Code generates; you read every line and ask about anything unclear   | Repetitive patterns you learn best by reading              |
| Screens, widgets, Riverpod controllers            | You write first; Claude Code reviews and fixes                              | This is where Flutter skill comes from                     |
| Tests                                             | You write the first test of each kind; Claude Code writes the rest          | You learn the pattern once, then save time                 |
| Bugs                                              | You read the error for 10 minutes first, then ask with the full stack trace | Builds debugging skill without getting stuck for hours     |

### Starter `CLAUDE.md`

Put this at the repository root. Claude Code reads it at the start of every session, so it stays consistent with this plan.

```markdown
# FieldOps
Flutter app in app/, NestJS API in api/. The project plan is in docs/PLAN.md.

## Stack
- Flutter: Riverpod 3 with riverpod_generator, go_router, dio, freezed, json_serializable
- API: NestJS, Drizzle ORM, PostgreSQL, JWT access + refresh tokens

## Rules
- Feature-first: lib/features/<feature>/{data,domain,presentation}
- Widgets never import dio; only repositories do
- Use @riverpod code generation; no legacy StateNotifier or StateProvider
- After model changes run: dart run build_runner build -d
- Run flutter analyze and flutter test before saying a task is done
- I am learning Flutter: for any new concept, explain it in 2-3 sentences in your reply

## Commands
- API: cd api && docker compose up -d && npm run start:dev
- App: cd app && flutter run --dart-define-from-file=env/dev.json
```

### Loop for each feature

1. Ask Claude Code to plan the feature from its spec section, in plan mode, before any code.
2. Let it generate the data layer; read it and ask questions.
3. Write the screen and controller yourself, then ask for a review.
4. Run `flutter analyze` and the tests, then commit once per checklist item.
5. Start a fresh Claude Code session at each new phase so old context doesn't confuse it.

### Prompts that work well

- "Read the Task management spec in docs/PLAN.md. Generate the `Task` freezed model, `Paginated<T>`, and `TaskRepository.getTasks(filters, page)`. No UI. Explain anything new about freezed."
- "Review my `task_list_screen.dart` for Riverpod mistakes and unnecessary rebuilds. Don't rewrite it; list the issues with line numbers."
- "Explain why this widget rebuilds every time I type in the search box, then show the smallest fix."

## Risks, portfolio polish and stretch goals

Most lost hours in a project like this come from setup problems, not features, so each known trap below has a fallback ready.

### Risks


| Risk                                | How you notice                         | Fallback                                                                               |
| ----------------------------------- | -------------------------------------- | -------------------------------------------------------------------------------------- |
| FCM and Gradle setup takes too long | Stuck for over 1 hour in Phase 7       | Ship the in-app inbox and on-device reminders first; add push last                     |
| Emulator can't reach the local API  | "Connection refused" on`localhost`     | Use`http://10.0.2.2:3000`, or run `adb reverse tcp:3000 tcp:3000` for a real phone     |
| Old tutorials use Riverpod 2 APIs   | `StateNotifierProvider` won't import   | Riverpod 3 moved it to`legacy.dart`; follow riverpod.dev and use `@riverpod` notifiers |
| Random logouts                      | Several requests fail with 401 at once | The single-flight refresh lock from Phase 3                                            |
| Emulator has no GPS fix             | Position is null                       | Set a location in the emulator's Extended Controls                                     |
| UI polish swallows hours            | A phase runs 30+ minutes over          | Stop at the checklist; polish only in Phase 9                                          |

### Portfolio checklist

- [ ]  README opens with a one-line pitch and a GIF of both roles
- [ ]  Screenshots: manager dashboard, task list with filters, issue report with photo, map
- [ ]  Architecture diagram, tech stack, and setup in 3 commands
- [ ]  Demo logins for one manager and one employee, from the seed data
- [ ]  Link to the Swagger docs and a CI badge
- [ ]  A "What I learned" section: 5 bullets on Flutter concepts
- [ ]  2-minute demo video and a downloadable APK on GitHub Releases
- [ ]  Clean commit history, one commit per checklist item

### Stretch goals (after the 50 hours)

- Offline mode: cache tasks with `drift` (SQLite) and queue status updates until the phone is online
- Live updates with WebSockets (`socket.io` on NestJS)
- Cursor-based pagination for very long lists
- Export a task report as PDF with the `pdf` package
- Flutter web build of the manager dashboard
- S3-compatible photo storage with MinIO in Docker
- Localization with `flutter_localizations` and ARB files
- iOS build, if you later join the Apple Developer Program

### Sources

- [Flutter: What's new in the docs](https://docs.flutter.dev/whats-new) — Flutter 3.50 release, 11 November 2026
- [flutter\_riverpod changelog on pub.dev](https://pub.dev/packages/riverpod/changelog) — Riverpod 3 and the move of `StateNotifierProvider` to `legacy.dart`
- [Free PostgreSQL hosting compared (Nov 2026)](https://rafftechnologies.com/learn/compare/free-postgresql-hosting) — Render free database expiry
- [8 best free PostgreSQL hosting services](https://www.itechguides.com/8-best-free-postgresql-hosting-services-updated-august-2026/) — Neon as a permanent free tier
