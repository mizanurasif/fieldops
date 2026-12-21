import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
/// Runs the auth actions. Its state only says whether one is in progress or
/// failed: `ref.watch(authControllerProvider).isLoading`.
///
/// PLACEHOLDER: no method calls the API yet, so every call succeeds.
class AuthController extends AsyncNotifier<void> {
  late final Dio dio;
  static const storage = FlutterSecureStorage();
  @override
  FutureOr<void> build() {
     dio = ref.read(dioProvider);
  }

  /// Returns true when the login worked.
  Future<bool> login({required String email, required String password}) {
    return _run(() async {
      try {
        final response = await dio.post(
          '/auth/login',
          data: {'email': email, 'password': password},
        );

        final accessToken = response.data['accessToken'];
        final refreshToken = response.data['refreshToken'];
        await storage.write(key: 'access_token', value: accessToken as String);
        await storage.write(key: 'refresh_token', value: refreshToken as String);
        //return true;

      } on DioException catch (e) {
          throw AppException.fromDio(e);
      }
    });
  }

  /// Returns true when the account was created.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(() async {
      // TODO(auth): call POST /auth/register.
      try {
        final response = await dio.post(
          '/auth/register',
          data: {'name': name,'email': email, 'password': password},
        );

        final accessToken = response.data['accessToken'];
        final refreshToken = response.data['refreshToken'];
        await storage.write(key: 'access_token', value: accessToken as String);
        await storage.write(key: 'refresh_token', value: refreshToken as String);
        //return true;

      } on DioException catch (e) {
          throw AppException.fromDio(e);
      }
    });
  }

  /// Returns true when the reset request was accepted.
  Future<bool> forgotPassword({required String email}) {
    return _run(() async {
      // TODO(auth): the API has no password-reset endpoint yet.
    });
  }

  /// Shows loading while [action] runs, and turns a thrown error into state.
  Future<bool> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
    return !state.hasError;
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
