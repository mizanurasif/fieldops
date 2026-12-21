import 'package:fieldops/features/deshboard/employee_home_screen.dart';
import 'package:fieldops/features/tasks/task_list_screen.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('employee can open the Tasks tab from the bottom nav', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    // The app starts on login. The placeholder login accepts any account.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'rahim@fieldops.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    // Role picker → employee shell, Home tab.
    await tester.tap(find.text('Employee'));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeHomeScreen), findsOneWidget);

    // Tap the Tasks tab → task list page.
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskListScreen), findsOneWidget);
  });
}
