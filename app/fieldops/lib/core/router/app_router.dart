import 'package:fieldops/core/router/employee_shell.dart';
import 'package:fieldops/core/router/manager_shell.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/auth/login_screen.dart';
import 'package:fieldops/features/auth/register_screen.dart';
import 'package:fieldops/features/deshboard/employee_home_screen.dart';
import 'package:fieldops/features/deshboard/manager_deshboard_screen.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/issue_details_screen.dart';
import 'package:fieldops/features/issues/issue_list_screen.dart';
import 'package:fieldops/features/issues/report_issue_screen.dart';
import 'package:fieldops/features/profile/profile_screen.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/task_add_screen.dart';
import 'package:fieldops/features/tasks/task_details_screen.dart';
import 'package:fieldops/features/tasks/task_list_screen.dart';
import 'package:fieldops/features/team/team_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Where each role lands after logging in.
String homeFor(Role role) {
  if (role == Role.manager) {
    return '/manager/dashboard';
  }
  return '/employee/home';
}

/// The app's router. It is a provider so `redirect` can read who is logged in.
final routerProvider = Provider<GoRouter>((ref) {
  // go_router re-runs `redirect` whenever this notifier changes. It changes
  // each time the auth state does (login, register, logout).
  final authChanged = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (previous, next) {
    authChanged.value++;
  });
  ref.onDispose(authChanged.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authChanged,
    redirect: (context, state) {
      final user = ref.read(authControllerProvider).value; // who is logged in?
      final path = state.matchedLocation; // where are they going?
      final onAuthPage = path == '/login' || path == '/register';

      // Rule 1: logged out, so only login and register are allowed.
      if (user == null) {
        if (onAuthPage) {
          return null;
        }
        return '/login';
      }

      // Rule 2: logged in, so leave login and register.
      final home = homeFor(user.role);
      if (onAuthPage) {
        return home;
      }

      // Rule 3: each role stays in its own section.
      if (user.isManager && !path.startsWith('/manager')) {
        return home;
      }
      if (!user.isManager && !path.startsWith('/employee')) {
        return home;
      }

      return null; // null means "go where you were going"
    },
    routes: _routes,
  );
});

final _routes = <RouteBase>[
  GoRoute(
    name: RouteNames.login,
    path: '/login',
    builder: (context, state) => const LoginScreen(),
  ),
  GoRoute(
    name: RouteNames.register,
    path: '/register',
    builder: (context, state) => const RegisterScreen(),
  ),

  // EMPLOYEE SHELL: one branch per bottom-nav tab, in the same order as the
  // tab icons in EmployeeShell. indexedStack keeps every tab alive, so a
  // tab's scroll position survives switching away and back.
  StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) =>
        EmployeeShell(navigationShell: navigationShell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.deshboardEmployee,
            path: '/employee/home',
            builder: (context, state) => const EmployeeHomeScreen(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.employeeTasks,
            path: '/employee/tasks',
            builder: (context, state) => const TaskListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final taskId = state.pathParameters['id']!;
                  final task = state.extra as Task;
                  return TaskDetailsScreen(taskId: taskId, task: task);
                },
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.employeeIssues,
            path: '/employee/issues',
            builder: (context, state) => const IssueListScreen(),
            routes: [
              GoRoute(
                name: RouteNames.reportIssue,
                path: 'new', // /employee/issues/new
                builder: (context, state) => const ReportIssueScreen(),
              ),
              // After 'new': routes are tried in order, and ':id' matches
              // anything.
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    IssueDetailsScreen(issueId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    name: RouteNames.employeeEditIssue,
                    path: 'edit', // /employee/issues/:id/edit
                    builder: (context, state) =>
                        ReportIssueScreen(issue: state.extra! as Issue),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.employeeProfile,
            path: '/employee/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  ),

  // MANAGER SHELL: same idea, with the manager's four tabs.
  StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) =>
        ManagerShell(navigationShell: navigationShell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.deshboardManager,
            path: '/manager/dashboard',
            builder: (context, state) => const ManageDeshboardScreen(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.managerTasks,
            path: '/manager/tasks',
            builder: (context, state) => const TaskListScreen(),
            routes: [
              GoRoute(
                name: RouteNames.managerAddTask,
                path: 'new', // /manager/tasks/new
                builder: (context, state) => const TaskAddScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final taskId = state.pathParameters['id']!;
                  final task = state.extra as Task;
                  return TaskDetailsScreen(
                    taskId: taskId,
                    task: task,
                    isManager: true,
                  );
                },
                routes: [
                  GoRoute(
                    name: RouteNames.managerEditTask,
                    path: 'edit', // /manager/tasks/:id/edit
                    builder: (context, state) =>
                        TaskAddScreen(task: state.extra! as Task),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.managerIssues,
            path: '/manager/issues',
            builder: (context, state) => const IssueListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    IssueDetailsScreen(issueId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    name: RouteNames.managerEditIssue,
                    path: 'edit', // /manager/issues/:id/edit
                    builder: (context, state) =>
                        ReportIssueScreen(issue: state.extra! as Issue),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            name: RouteNames.managerTeam,
            path: '/manager/team',
            builder: (context, state) => const TeamScreen(),
          ),
        ],
      ),
    ],
  ),
];
