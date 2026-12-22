import 'package:fieldops/features/auth/login_screen.dart';
import 'package:fieldops/features/auth/register_screen.dart';
import 'package:fieldops/features/deshboard/employee_home_screen.dart';
import 'package:fieldops/features/deshboard/manager_deshboard_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_auth.dart';

void main() {
  Finder field(String label) {
    return find.widgetWithText(TextFormField, label);
  }

  Future<void> logIn(WidgetTester tester, String email, String password) async {
    await tester.enterText(field('Email'), email);
    await tester.enterText(field('Password'), password);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
  }

  group('login page', () {
    testWidgets('shows errors for empty fields and stays put', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('rejects an invalid email', (tester) async {
      await pumpApp(tester);

      await logIn(tester, 'not-an-email', testPassword);

      expect(find.text('Enter a valid email'), findsOneWidget);
    });

    testWidgets('a manager lands on the dashboard', (tester) async {
      await pumpApp(tester);

      await logIn(tester, managerEmail, testPassword);

      expect(find.byType(ManageDeshboardScreen), findsOneWidget);
    });

    testWidgets('an employee lands on Home', (tester) async {
      await pumpApp(tester);

      await logIn(tester, 'rahim@fieldops.test', testPassword);

      expect(find.byType(EmployeeHomeScreen), findsOneWidget);
    });

    testWidgets('a wrong password shows the API message', (tester) async {
      await pumpApp(tester);

      await logIn(tester, 'rahim@fieldops.test', 'wrong-password');

      expect(find.text('Wrong email or password'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('forgot password says it is not available yet', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.text('Password reset is not available yet.'), findsOneWidget);
    });
  });

  group('register page', () {
    testWidgets('opens from login, and its link goes back', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Registration'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);

      await tester.tap(find.text('Already have an account? Log in'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('rejects an empty username and a short password', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Registration'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Email'), 'rahim@fieldops.test');
      await tester.enterText(field('Password'), 'short');
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your username'), findsOneWidget);
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('a new account lands on the employee Home', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Registration'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Username'), 'Rahim');
      await tester.enterText(field('Email'), 'rahim@fieldops.test');
      await tester.enterText(field('Password'), 'long enough');
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      expect(find.byType(EmployeeHomeScreen), findsOneWidget);
    });
  });
}
