import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('employee can open the Tasks tab from the bottom nav', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    // Role picker → employee shell, Home tab.
    await tester.tap(find.text('Employee'));
    await tester.pumpAndSettle();
    expect(find.text('Employee Asif'), findsOneWidget);

    // Tap the Tasks tab → task list page.
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('TaskListScreen'), findsOneWidget);
  });
}
