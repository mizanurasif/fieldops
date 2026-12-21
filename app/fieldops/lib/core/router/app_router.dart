import 'package:fieldops/core/router/employee_shell.dart';
import 'package:fieldops/core/router/manager_shell.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/features/auth/login_screen.dart';
import 'package:fieldops/features/auth/register_screen.dart';
import 'package:fieldops/features/deshboard/employee_home_screen.dart';
import 'package:fieldops/features/deshboard/manager_deshboard_screen.dart';
import 'package:fieldops/features/issues/issue_list_screen.dart';
import 'package:fieldops/features/profile/profile_screen.dart';
import 'package:fieldops/features/tasks/task_list_screen.dart';
import 'package:fieldops/features/team/team_screen.dart';
import 'package:fieldops/main.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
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
    GoRoute(
      name: RouteNames.rolePicker,
      path: '/',
      builder: (context, state) => const HomePage(),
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
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              name: RouteNames.employeeIssues,
              path: '/employee/issues',
              builder: (context, state) => const IssueListScreen(),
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
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              name: RouteNames.managerIssues,
              path: '/manager/issues',
              builder: (context, state) => const IssueListScreen(),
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
  ],
);
