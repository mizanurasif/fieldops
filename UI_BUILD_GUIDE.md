# FieldOps: UI Design and Build Guide (Flutter-first MVP)

This guide turns the project plan into screens you can build in order. Every screen runs on fake in-memory data first. The backend comes later and replaces only the data layer.

**Design level for now:** plain Material 3 screens with correct structure, states and colours. No custom illustrations, animations or fine-tuned spacing. That polish comes after the MVP works.

---

## Part 1: The design

### 1.1 Design tokens

Define these once in `core/theme/` and never hard-code colours in screens.

**Base theme:** `ColorScheme.fromSeed(seedColor: Color(0xFF1565C0))` (a work-app blue), with both light and dark modes, `useMaterial3: true`.

**Priority** (a chip plus a 4 px left border on task cards)

| Priority | Colour | Hex |
| --- | --- | --- |
| URGENT | Red | `#D32F2F` |
| HIGH | Orange | `#F57C00` |
| MEDIUM | Blue | `#1976D2` |
| LOW | Grey | `#757575` |

**Task status** (status badge)

| Status | Colour | Icon |
| --- | --- | --- |
| PENDING | Amber `#FFA000` | `Icons.schedule` |
| IN_PROGRESS | Blue `#1976D2` | `Icons.autorenew` |
| COMPLETED | Green `#388E3C` | `Icons.check_circle` |
| CANCELLED | Grey `#9E9E9E` | `Icons.cancel` |

**Issue severity:** LOW grey, MEDIUM orange, HIGH red. **Issue status:** OPEN red, ACKNOWLEDGED amber, RESOLVED green.

**Overdue:** a red "Overdue" badge, shown when `dueAt < now` and the status is PENDING or IN_PROGRESS.

**Spacing scale:** 4, 8, 12, 16, 24. Screen padding is 16. Card corner radius is 12.

> Put the token colours in a `ThemeExtension` (for example `AppColors`) so they work in both light and dark mode and you can read them with `Theme.of(context).extension<AppColors>()`.

### 1.2 Shared components (`core/widgets/`)

Build these once and reuse them everywhere. They are what keeps the UI consistent while it's still plain.

| Widget | What it shows | Used on |
| --- | --- | --- |
| `PriorityChip` | Small coloured chip: "Urgent" | Task cards, task detail |
| `StatusBadge` | Icon + label in the status colour | Task cards, task detail, issues |
| `OverdueBadge` | Red "Overdue" pill | Task cards, dashboards |
| `TaskCard` | Title, location, due time, assignee, priority chip, status badge, coloured left border | Task lists, dashboards |
| `IssueCard` | Title, category icon, severity, status, time ago | Issue lists |
| `StatCard` | Big number + label + icon | Dashboards |
| `LoadingView` | Grey placeholder boxes in the shape of the content ("skeleton") | Every async screen |
| `EmptyView` | Icon + message + optional action button | Every list |
| `ErrorView` | Message + "Retry" button | Every async screen |
| `SectionHeader` | Title + optional "See all" | Dashboards, detail screens |
| `NotificationBell` | Bell icon with unread-count badge | App bar on both roles |

Every screen that loads data handles all three `AsyncValue` states:

```dart
ref.watch(tasksProvider).when(
  data: (tasks) => tasks.isEmpty ? const EmptyView(...) : TaskListView(tasks),
  loading: () => const LoadingView(),
  error: (e, _) => ErrorView(message: e.toString(), onRetry: () => ref.invalidate(tasksProvider)),
);
```

### 1.3 Navigation map

Each role gets its own bottom-navigation shell. Use go_router's `StatefulShellRoute.indexedStack` so every tab keeps its state: scroll position and filters survive switching tabs, which the spec requires.

```text
/splash                     (decides where to go)
/login
/register

EMPLOYEE SHELL (bottom nav: Home · Tasks · Issues · Profile)
/employee/home              Employee dashboard
/employee/tasks             My tasks list
/employee/tasks/:id         Task detail  →  status update sheet (bottom sheet, not a route)
/employee/issues            My issues
/employee/issues/new        Report issue form
/employee/issues/:id        Issue detail
/employee/profile           Profile + logout

MANAGER SHELL (bottom nav: Dashboard · Tasks · Issues · Team)
/manager/dashboard          Manager dashboard
/manager/tasks              All tasks list
/manager/tasks/new          Create task
/manager/tasks/:id          Task detail
/manager/tasks/:id/edit     Edit task
/manager/issues             Issues inbox
/manager/issues/:id         Issue detail (acknowledge / resolve)
/manager/team               Team list  (tab bar inside: List | Map)
/manager/team/:id           Employee profile
/manager/profile            Profile + logout (opened from app-bar avatar)

SHARED
/notifications              Notification inbox (opened from the bell)
```

**Redirect rules:** not logged in → `/login`. Manager → `/manager/...`. Employee → `/employee/...`. An employee who opens a `/manager/...` link is sent to `/employee/home`.

### 1.4 Screen wireframes

These are layout sketches, not pixel designs. The 18 screens are listed in the build steps; only the ones with non-obvious layouts are drawn here.

**Login**

```text
┌─────────────────────────────┐
│         [App logo]          │
│          FieldOps           │
│                             │
│  Email    [______________]  │
│  Password [__________] 👁   │
│                             │
│  [        Log in         ]  │
│  No account? Register       │
│  ─────── dev only ───────   │
│  [Login as Manager]         │
│  [Login as Employee]        │
└─────────────────────────────┘
```

The two dev-only buttons fill in a seeded demo account so you can switch roles in one tap. Hide them with `kDebugMode`.

**Employee dashboard (Home)**

```text
┌─────────────────────────────┐
│ Good morning, Rahim    🔔3  │
│ You have 4 tasks today      │
│ ┌──────┐┌──────┐┌──────┐    │
│ │  3   ││  2   ││  12  │    │  StatCards: Pending / In progress / Done this week
│ └──────┘└──────┘└──────┘    │
│ Next deadlines              │
│ ▌Fix pump — 2h 15m left     │  TaskCard (compact) with countdown
│ ▌Meter check — 5h left      │
│ ▌Site survey — tomorrow     │
│ Recent activity             │
│  • You completed "Valve…"   │
│ [   ⚠  Report an issue   ]  │  Large filled button
├─────────────────────────────┤
│ Home  Tasks  Issues Profile │
└─────────────────────────────┘
```

**Task list (both roles)**

```text
┌─────────────────────────────┐
│ Tasks                  🔔   │
│ [🔍 Search tasks…        ]  │  400 ms debounce
│ (Pending)(In progress)(Done)│  FilterChips, horizontally scrollable
│ (Urgent)(High) Sort: Due ▾  │
│ ┃ Fix water pump    URGENT  │
│ ┃ 📍 Mirpur 10  ⏰ Today 3pm │  TaskCard, red left border
│ ┃ ● In progress   Overdue   │
│ ┃ ...                       │
│        (loading more…)      │  infinite scroll, 20 per page
├─────────────────────────────┤
│ (manager only)        [ + ] │  FAB → Create task
└─────────────────────────────┘
```

**Task detail**

```text
┌─────────────────────────────┐
│ ← Fix water pump      ✏️    │  edit icon: manager only
│ [URGENT] [● In progress]    │
│ Due: Today 3:00 PM (2h left)│
│ Assigned to: Rahim Uddin    │
│ 📍 Mirpur 10, Dhaka  [Map]  │
│ Description                 │
│ The main pump at…           │
│ Photos                      │
│ [img][img][img]             │  horizontal gallery, tap = full screen
│ Activity                    │
│ ○ Started — 10:02 AM        │  timeline (vertical line + dots)
│ ○ Created — yesterday       │
│ [  Update status  ]         │  employee only → bottom sheet
└─────────────────────────────┘
```

**Status update sheet (employee, bottom sheet)**

```text
┌─────────────────────────────┐
│ Update status               │
│ ( ) Pending                 │
│ (•) In progress             │
│ ( ) Completed               │
│ Note (optional) [_________] │
│ [📷 Add photo]  (on Completed)
│ 📍 Location captured ✓      │
│ [        Save         ]     │
└─────────────────────────────┘
```

**Create / edit task (manager)**

```text
┌─────────────────────────────┐
│ ← New task           Save   │
│ Title       [____________]  │
│ Description [____________]  │
│ Priority  (Low)(Med)(High)(Urgent)   SegmentedButton
│ Deadline  [📅 12 Dec] [⏰ 3 PM] │
│ Assignee  [Rahim Uddin   ▸] │  → searchable picker (full-screen list)
│ Location  [Mirpur 10     ]  │
│ Lat/Lng   [optional]        │
└─────────────────────────────┘
```

**Report issue (employee)**

```text
┌─────────────────────────────┐
│ ← Report issue              │
│ Title       [____________]  │
│ Category    [Safety     ▾]  │
│ Severity    [High       ▾]  │
│ Description [____________]  │  min 10 characters
│ Photos (max 3)              │
│ [+📷][img][img]             │  camera or gallery
│ [📎 Attach PDF]             │
│ 📍 23.80, 90.36             │
│ Address [Road 5, Mirpur  ]  │  auto-filled, editable
│ Link to task [None      ▾]  │
│ [       Submit          ]   │
└─────────────────────────────┘
```

**Manager dashboard**

```text
┌─────────────────────────────┐
│ Dashboard     ⚠ 5 open  🔔  │  open-issues badge
│ ┌─────┐┌─────┐┌─────┐┌─────┐│
│ │ 34  ││ 21  ││ 18  ││  6  ││  Pending / In progress / Done this week / Overdue
│ └─────┘└─────┘└─────┘└─────┘│  (2×2 grid on a phone)
│ Tasks by status   [pie]     │
│ Tasks by priority [bars]    │
│ Needs attention             │
│ ▌Fix pump  URGENT  Overdue  │
│ Latest activity (10)        │
├─────────────────────────────┤
│ Dash  Tasks  Issues  Team   │
└─────────────────────────────┘
```

**Team (manager): tabs List | Map**

```text
List tab:  avatar · name · "3 active tasks" · "seen 20 min ago"
Map tab:   flutter_map with OSM tiles
           ● blue person markers = employee last check-ins
           ▲ task markers coloured by priority
           tap marker → bottom sheet with details + "Open"
           "© OpenStreetMap contributors" always visible
```

---

## Part 2: Build order

### Why this order

1. **Foundation before screens.** The theme, shared widgets, router and fake data are used by every later screen. Building them first means each feature screen is mostly assembly.
2. **Auth before features.** Every screen depends on knowing who is logged in and their role.
3. **Tasks before dashboards.** Dashboards only summarise tasks. Build what produces the data before what counts it.
4. **Employee before manager inside tasks.** The employee path (list → detail → change status) is simpler and teaches the core patterns. The manager forms reuse the same list and detail.
5. **Device features late.** Camera, GPS, notifications and maps need permissions and plugins. They're easier once the app's structure is solid.

### Step overview

| Step | What you build | Est. hours |
| --- | --- | --- |
| 0 | Project setup | 1.5 |
| 1 | Theme + shared widgets | 2.5 |
| 2 | Models + fake backend | 3 |
| 3 | Router + role shells + auth screens | 4 |
| 4 | Task list + task detail (employee) | 4 |
| 5 | Status update sheet | 2 |
| 6 | Manager tasks: create, edit, assignee picker | 3.5 |
| 7 | Dashboards (both roles) | 4 |
| 8 | Issue reporting + issue lists | 5 |
| 9 | Notification inbox + local reminders | 2.5 |
| 10 | Team list + map | 2 |
| 11 | Profile + logout + MVP check | 1.5 |
| | **Total** | **≈ 36** |

That leaves about 14 of your 50 hours for the backend, connecting it, and tests.

> **Who writes what** (from the plan): ask Claude Code to generate models, the fake backend and repositories, then read them. Write screens and controllers yourself first, then ask for a review.

---

### Step 0: Project setup (1.5 h)

From the project root:

```bash
git init
flutter create --org com.yourname --platforms=android app
cd app
flutter pub add flutter_riverpod riverpod_annotation go_router freezed_annotation json_annotation intl flutter_secure_storage infinite_scroll_pagination fl_chart image_picker file_picker geolocator geocoding flutter_map latlong2 flutter_local_notifications cached_network_image
flutter pub add -d riverpod_generator build_runner freezed json_serializable very_good_analysis mocktail
```

- In `analysis_options.yaml`, include `package:very_good_analysis/analysis_options.yaml`.
- Create `env/dev.json` containing `{"USE_FAKE_API": true}`.
- Create the folder skeleton: `lib/core/{theme,widgets,router,fake,storage}` and `lib/features/{auth,dashboard,tasks,issues,notifications,team,profile}/{data,domain,presentation}`.
- Wrap `runApp` in a `ProviderScope`.

**Packages added later with the backend:** `dio`, `pretty_dio_logger`, `firebase_core`, `firebase_messaging`.

**Done when:** `flutter run` shows the counter app on the emulator and `flutter analyze` is clean.
**You learn:** project anatomy, `pubspec.yaml`, hot reload vs hot restart.

---

### Step 1: Theme and shared widgets (2.5 h)

- `core/theme/app_theme.dart`: light and dark `ThemeData`, plus the `AppColors` theme extension with the priority and status colours.
- `core/widgets/`: build every widget from section 1.2 except `TaskCard`/`IssueCard` (those need models, so they come in Steps 4 and 8).
- Build a temporary `WidgetGalleryScreen` that shows every shared widget in both themes. It's your mini design system; delete it later.

**Done when:** the gallery looks right in light and dark mode.
**You learn:** `StatelessWidget`, constructors and `const`, `ThemeData`, `ThemeExtension`, `Row`/`Column`/`Padding`/`Container`.

---

### Step 2: Models and fake backend (3 h)

**Ask Claude Code to generate this, then read every line.**

- `domain/`: freezed models `User`, `Task`, `TaskActivity`, `Issue`, `Attachment`, `AppNotification`, `Paginated<T>`, plus enums `Role`, `TaskStatus`, `Priority`, `IssueCategory`, `IssueSeverity`, `IssueStatus` and `NotificationType`. Field names match the plan's data model and every model has `fromJson`.
- `core/fake/fake_backend.dart`: a single in-memory store (users, tasks, activities, issues, notifications) plus `currentUserId` (the fake "session"). Seed it with 1 manager, 20 employees, about 100 tasks and 15 issues, with coordinates in your city and deadlines spread around today.
- `features/*/data/`: an abstract repository and a `Fake…Repository` per feature. Fakes:
  - wait 300–600 ms (`Future.delayed`) so loading states are visible;
  - return `Paginated<T>` with the planned filters, search and sort;
  - enforce roles: employees get only their own tasks and issues, and manager-only calls throw `AppException(403)`;
  - create side effects the real API will create: a status change adds a `TaskActivity` and a notification for the manager.
- One provider per repository that returns the fake now and the API version later.

> **Freezed 3 note:** models must be declared as `abstract class Task with _$Task` (or `sealed class`). Many tutorials still show the older form without `abstract`.

**Done when:** `dart run build_runner build -d` succeeds. Ask Claude Code to write a small unit test proving that an employee only sees their own tasks.
**You learn:** immutable models, `copyWith`, code generation, `Future`/`async`/`await`, and the repository pattern.

---

### Step 3: Router, role shells and auth screens (4 h)

Screens: **Splash, Login, Register**, plus both **bottom-nav shells** with placeholder tabs.

- `AuthController` (`@riverpod` `AsyncNotifier<User?>`) with `login`, `register`, `logout` and `restoreSession`.
- Store a fake token in `flutter_secure_storage` so the session survives an app restart.
- `core/router/app_router.dart`: all routes from section 1.3, with `redirect` based on the auth state, and `StatefulShellRoute.indexedStack` for both shells.
- Login and Register forms use `Form` + `TextFormField` validators (email format, password length ≥ 8), plus the dev quick-login buttons.

**Done when:**
- Wrong credentials show a readable message.
- Restarting the app keeps you logged in.
- After logout, the back button can't return into the app.
- Typing `/manager/dashboard` as an employee redirects to `/employee/home`.

**You learn:** forms and validation, `AsyncValue`, `ref.watch` vs `ref.read`, go_router redirects and nested navigation.

---

### Step 4: Task list and task detail, employee first (4 h)

Screens: **Task list, Task detail**, and the `TaskCard` widget.

- Use `infinite_scroll_pagination` with 20 per page. Version 5 changed its API, so follow the package's current README rather than older tutorials.
- Debounce the search box by 400 ms with a `Timer` inside the controller.
- Status and priority `FilterChip`s and a sort menu. Keep the filter state in a provider, not in the widget, so it survives tab switches.
- Task detail is a family provider (`taskDetailProvider(id)`) and shows the photo gallery and activity timeline.

**Done when:** scrolling loads more tasks, search and filters combine, and the empty, error and end-of-list states each show their own widget.
**You learn:** `ListView.builder`, family providers, route parameters, `Timer` debouncing.

---

### Step 5: Status update sheet (2 h)

- `showModalBottomSheet` with status radio buttons, an optional note, and (when Completed) an optional photo from `image_picker`.
- Capture GPS with `geolocator` on save. Add the location permissions to `AndroidManifest.xml` and handle denial with a message and an "Open settings" button.
- After saving, `ref.invalidate` the task detail, the task list and the dashboard providers.

**Done when:** PENDING → IN_PROGRESS → COMPLETED works, the timeline shows each change, and the list reflects it without a manual refresh.
**You learn:** bottom sheets, platform permissions, provider invalidation.

---

### Step 6: Manager tasks: create, edit, assignee picker (3.5 h)

- Reuse the Step 4 list and detail under `/manager/tasks`. The manager sees all tasks and an "Assignee" filter.
- Create/Edit form: `SegmentedButton` for priority, `showDatePicker` + `showTimePicker` for the deadline, and a searchable full-screen assignee picker that returns the chosen user with `context.pop(user)`.
- Cancel task (soft delete to CANCELLED) with a confirm dialog.
- Creating or reassigning a task adds a `TASK_ASSIGNED` notification for the employee in the fake backend.

**Done when:** a manager creates a task, logs in as that employee (quick login), and sees it in their list.
**You learn:** larger forms, date and time pickers, returning results from a route.

---

### Step 7: Dashboards (4 h)

Screens: **Employee dashboard, Manager dashboard**.

- Add a `getManagerDashboard()` / `getEmployeeDashboard()` method to a `DashboardRepository` (fake) that returns one summary object, matching the plan's `/dashboard/*` endpoints.
- Manager: 2×2 `StatCard` grid, `fl_chart` `PieChart` (by status) and `BarChart` (by priority), a needs-attention list, and the latest 10 activities.
- Employee: greeting, today's count, next 3 deadlines with a live countdown, and the "Report issue" button.
- Both: `RefreshIndicator` for pull-to-refresh and the skeleton `LoadingView`.

**Done when:** the numbers match the task list, and pull-to-refresh and retry both work.
**You learn:** `CustomScrollView` and slivers, `GridView`, charts, `RefreshIndicator`.

---

### Step 8: Issue reporting (5 h)

Screens: **Report issue form, My issues, Issue detail, Manager issues inbox**, plus the `IssueCard` widget.

- Form: dropdowns for category and severity, description of at least 10 characters, up to 3 photos (camera or gallery with `image_picker`, `maxWidth: 1600`), one PDF via `file_picker`, and an optional link to one of the employee's tasks.
- Location: `geolocator` for coordinates and `geocoding` for a readable address in an editable field.
- Camera permission and the denied state, like Step 5.
- A fake upload progress bar: the fake repository reports progress through a callback, so the UI is ready for Dio's `onSendProgress` later.
- Manager inbox: filter by status, and acknowledge or resolve from the detail screen. Each action creates a notification for the reporter.

**Done when:** an employee reports an issue with photos and the manager sees it in the inbox with the open-issues badge updated.
**You learn:** platform plugins, files and images, dropdowns, combining several async inputs in one form.

---

### Step 9: Notification inbox and local reminders (2.5 h)

Screen: **Notification inbox**, plus `NotificationBell` in both app bars.

- List with unread styling, tap to mark as read and open the linked task or issue (`context.push('/employee/tasks/$id')`), and "Mark all read".
- `flutter_local_notifications`: schedule deadline reminders 24 h and 1 h before `dueAt` for the employee's tasks, and ask for notification permission after login (Android 13+).

**Done when:** the bell count updates after actions from Steps 5, 6 and 8, and tapping a notification opens the right screen.
**You learn:** badges, deep-link routes, scheduled local notifications.

---

### Step 10: Team list and map (2 h)

Screens: **Team list (List | Map tabs), Employee profile**.

- List: each employee's active task count and "last seen", for example "20 min ago" (format with `intl`).
- Map: `flutter_map` with `TileLayer` (OSM), `MarkerLayer` for employees and tasks, a marker-tap bottom sheet, and a `RichAttributionWidget` for the OSM credit.

**Done when:** tapping a marker opens a sheet that links to the employee or task.
**You learn:** `TabBar`/`TabBarView`, third-party map widgets, overlays.

---

### Step 11: Profile, logout and MVP check (1.5 h)

- Profile screen: name, email, role, and a logout button.
- Walk through the "Done when" lists in the project plan's Feature specs and tick what works. Write down anything missing instead of fixing it now.

**MVP is done when** both roles can complete their whole flow on fake data:

- **Manager:** create a task → see it on the dashboard → see the employee's status changes → handle a reported issue.
- **Employee:** see a new task → start it → complete it with a photo → report an issue.

---

## Part 3: After the MVP

1. **Backend:** build the NestJS API (the plan's Phase 1). Its responses already match your fake repositories.
2. **Connect:** add `dio`, write an `Api…Repository` for each feature, and switch the providers using `USE_FAKE_API`. Screens shouldn't change.
3. **Real auth:** add the JWT interceptor with single-flight refresh.
4. **Real push:** add FCM (`firebase_messaging`) and keep the local reminders.
5. **UI polish:** spacing, typography, empty-state illustrations, transitions, app icon and splash.
6. **Tests, CI, README:** follow the plan's Phase 9.
