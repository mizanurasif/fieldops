import 'package:fieldops/core/router/app_router.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // appRouter is shared by all tests in this file, so start each on login.
  setUp(() => appRouter.go('/login'));

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();
  }

  testWidgets('login shows errors for empty fields and stays put', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('forgot password says it is not available yet', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Password reset is not available yet.'), findsOneWidget);
  });

  testWidgets('the login link on register goes back to login', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Registration'));
    await tester.pumpAndSettle();
    expect(field('Username'), findsOneWidget);

    await tester.tap(find.text('Already have an account? Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Registration'), findsOneWidget);
  });

  testWidgets('register rejects a short password, then returns to login', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Registration'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Username'), 'Rahim');
    await tester.enterText(field('Email'), 'rahim@fieldops.test');
    await tester.enterText(field('Password'), 'short');
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters'), findsOneWidget);

    await tester.enterText(field('Password'), 'long enough');
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Registration'), findsOneWidget);
  });
}
