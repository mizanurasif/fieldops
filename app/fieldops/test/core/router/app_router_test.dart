import 'package:fieldops/core/router/app_router.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/auth/login_screen.dart';
import 'package:fieldops/features/deshboard/employee_home_screen.dart';
import 'package:fieldops/features/deshboard/manager_deshboard_screen.dart';
import 'package:fieldops/features/tasks/task_list_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth.dart';

/// Opens [path] the way a typed URL or a notification tap would.
Future<void> goTo(WidgetTester tester, String path) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MyApp)),
  );
  container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
}

void main() {
  group('logged out', () {
    testWidgets('the app opens on login', (tester) async {
      await pumpApp(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('a protected page sends you to login', (tester) async {
      await pumpApp(tester);

      await goTo(tester, '/employee/tasks');

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('employee', () {
    testWidgets('opens on Home and can switch to the Tasks tab', (
      tester,
    ) async {
      await pumpApp(tester, user: testUser(Role.employee));
      expect(find.byType(EmployeeHomeScreen), findsOneWidget);

      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();

      expect(find.byType(TaskListScreen), findsOneWidget);
    });

    testWidgets('is sent back from a manager page', (tester) async {
      await pumpApp(tester, user: testUser(Role.employee));

      await goTo(tester, '/manager/team');

      expect(find.byType(EmployeeHomeScreen), findsOneWidget);
    });

    testWidgets('is sent away from the login page', (tester) async {
      await pumpApp(tester, user: testUser(Role.employee));

      await goTo(tester, '/login');

      expect(find.byType(EmployeeHomeScreen), findsOneWidget);
    });

    testWidgets('logging out from Profile returns to login', (tester) async {
      await pumpApp(tester, user: testUser(Role.employee));

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('manager', () {
    testWidgets('opens on the dashboard', (tester) async {
      await pumpApp(tester, user: testUser(Role.manager));

      expect(find.byType(ManageDeshboardScreen), findsOneWidget);
    });

    testWidgets('is sent back from an employee page', (tester) async {
      await pumpApp(tester, user: testUser(Role.manager));

      await goTo(tester, '/employee/home');

      expect(find.byType(ManageDeshboardScreen), findsOneWidget);
    });

    testWidgets('logging out from Team returns to login', (tester) async {
      await pumpApp(tester, user: testUser(Role.manager));

      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Log out'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
