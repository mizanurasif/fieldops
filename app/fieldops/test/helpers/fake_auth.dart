import 'dart:async';

import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/auth/domain/role.dart';
import 'package:fieldops/features/auth/domain/user.dart';
import 'package:fieldops/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_dashboards.dart';

/// The only password the fake accepts.
const testPassword = 'password123';

/// Logging in with this email gives a manager; any other email an employee.
const managerEmail = 'manager@fieldops.test';

User testUser(Role role) {
  return User(
    id: 'user-1',
    name: 'Test User',
    email: 'test@fieldops.test',
    role: role,
    phone: null,
    avatarUrl: null,
  );
}

/// Behaves like the real AuthController but never calls the API or touches
/// secure storage, so widget tests run without a server.
class FakeAuthController extends AuthController {
  FakeAuthController({this.startUser});

  /// Who is logged in when the app starts. Null means logged out.
  final User? startUser;

  @override
  FutureOr<User?> build() {
    return startUser;
  }

  @override
  Future<bool> login({required String email, required String password}) async {
    if (password != testPassword) {
      state = AsyncError(
        const AppException('Wrong email or password', statusCode: 401),
        StackTrace.current,
      );
      return false;
    }

    var role = Role.employee;
    if (email == managerEmail) {
      role = Role.manager;
    }
    state = AsyncData(testUser(role));
    return true;
  }

  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    // New accounts are always employees, like on the real API.
    state = AsyncData(testUser(Role.employee));
    return true;
  }

  @override
  Future<void> logout() async {
    state = const AsyncData(null);
  }
}

/// Starts the app with the fake auth. Pass [user] to start logged in.
Future<void> pumpApp(WidgetTester tester, {User? user}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(() {
          return FakeAuthController(startUser: user);
        }),
        ...fakeDashboardOverrides,
      ],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
}
