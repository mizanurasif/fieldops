# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

FieldOps: an Android-first Flutter app where a manager assigns and tracks field tasks for ~20 employees, and employees update task status and report issues with photos and GPS. The full spec (data model, 24 endpoints, feature "done when" checklists, roadmap) is in `FieldOps — 50-Hour Flutter Project Plan.md`. Read the relevant section of it before building a feature.

## Current goal: Flutter-first MVP

The order differs from the plan's roadmap. Build almost all basic features in the Flutter app first, against fake in-memory data. Build the NestJS + PostgreSQL backend afterwards (in `api/`) and connect it. UI polish comes later: functional, plain Material 3 screens are enough for now.

`UI_BUILD_GUIDE.md` has the screen designs (tokens, shared widgets, route map, wireframes) and the step-by-step build order. Follow its order and its route and widget names.

What this means for the code:

- Each feature's `data/` layer exposes an abstract repository (e.g. `TaskRepository`). For now, a `Fake…Repository` implements it with in-memory seed data (1 manager, ~20 employees, ~100 tasks, ~15 issues) and a short simulated delay. Later, an `Api…Repository` built on Dio replaces it. The Riverpod provider for each repository is the only place that picks the implementation.
- Fakes must behave like the planned API, so the switch to the backend touches only the data layer:
  - Lists return `Paginated<T>` (`data` + `meta {page, limit, total, totalPages}`, limit max 50) and support the same filters, search and sort as the plan's "Shared conventions".
  - Enforce the server's role rules: employees see only their own tasks and issues, manager-only actions throw a 403-style `AppException`.
  - Use the plan's enums and field names exactly (`TaskStatus`, `Priority`, `IssueCategory`, `IssueSeverity`, `IssueStatus`, `NotificationType`, `Role`).
- Fake auth: seeded demo accounts log in and get a user with a role. Router role redirects and the splash session check work the same as they will with real JWTs.
- Features that need a server (FCM push, file uploads, the deadline cron) get stand-ins: an in-app notification inbox fed by the fake repositories, `flutter_local_notifications` for reminders, and attachments kept as local file paths. Real FCM comes with the backend.

## Repository layout

- `app/`: Flutter app. It is empty right now and needs scaffolding with `flutter create` (Android first; keep the code cross-platform).
- `api/`: NestJS API, not started (later phase).

## Flutter architecture

The plan specifies a feature-first structure under `app/lib/`:

- `core/`: `network/` (Dio client, auth interceptor, `AppException`), `storage/` (secure token storage), `router/` (go_router + role redirects), `notifications/`, `theme/`, `widgets/` (shared loading, empty and error states, priority chip, status badge).
- `features/<feature>/{data,domain,presentation}` for auth, dashboard, tasks, issues, notifications, team, profile.
  - `domain`: freezed models and enums. Use-case classes are deliberately skipped.
  - `data`: repositories. They are the only code that touches Dio or fake data, and they map errors to `AppException`.
  - `presentation`: screens, widgets and `@riverpod` `AsyncNotifier` controllers. Widgets only read providers and call controller methods.
- Routes: `/login`, `/manager/...`, `/employee/...`. go_router's `redirect` sends logged-out users to login and each role to its own section. Notification taps deep-link to task and issue routes.
- After any create, update or status change, invalidate the affected list, detail and dashboard providers.

## Rules

- State: Riverpod 3 with `@riverpod` code generation. Don't use legacy `StateNotifier`/`StateProvider` (Riverpod 3 moved them to `legacy.dart`, and older tutorials still show them).
- Models: `freezed` + `json_serializable`. Write `fromJson` even while using fakes, so the API swap needs no model changes.
- Widgets never import `dio`.
- Lints: `very_good_analysis`.
- Maps: `flutter_map` with OpenStreetMap tiles, and the OSM attribution must stay visible. Don't use Google Maps (it needs a billing account).
- All tools must be free. No paid services.
- The user is learning Flutter. When a reply introduces a new Flutter, Dart or Riverpod concept, explain it in 2-3 sentences.

## Commands (run from `app/`)

```bash
flutter pub get
dart run build_runner build -d          # after changing freezed/json/riverpod-annotated files
dart run build_runner watch -d          # continuous codegen while developing
flutter analyze
flutter test                            # all tests
flutter test test/path/to/file_test.dart                 # one file
flutter test test/path/to/file_test.dart --plain-name "test name"   # one test
flutter run --dart-define-from-file=env/dev.json
flutter build apk --release
```

Run `flutter analyze` and `flutter test` before saying a task is done.

Install packages with `flutter pub add <name>` rather than pinning versions. The package list is in the plan's "Tech stack" section.

Backend phase (later): `cd api && docker compose up -d && npm run start:dev`. The Android emulator reaches the host API at `http://10.0.2.2:3000`. A real phone needs `adb reverse tcp:3000 tcp:3000`.
