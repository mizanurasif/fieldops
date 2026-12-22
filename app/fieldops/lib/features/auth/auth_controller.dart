import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/domain/user.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Who is logged in: `null` when nobody is. The router reads this to send each
/// role to its own screens, and screens can read it to show the user's name.
class AuthController extends AsyncNotifier<User?> {
  static const _storage = FlutterSecureStorage();

  Dio get _dio => ref.read(dioProvider);

  /// Nobody is logged in when the app starts.
  @override
  FutureOr<User?> build() {
    return null;
  }

  /// Returns true when the login worked.
  Future<bool> login({required String email, required String password}) async {
    state = const AsyncLoading();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'password': password},
      );
      final data = response.data!;
      await _saveTokens(data);

      final user = User.fromJson(data['user'] as Map<String, dynamic>);
      state = AsyncData(user);
      return true;
    } on DioException catch (e, stackTrace) {
      state = AsyncError(AppException.fromDio(e), stackTrace);
      return false;
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      return false;
    }
  }

  /// Creates the account and logs in. Returns true when it worked.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {'name': name, 'email': email, 'password': password},
      );
      final data = response.data!;
      await _saveTokens(data);

      final user = User.fromJson(data['user'] as Map<String, dynamic>);
      state = AsyncData(user);
      return true;
    } on DioException catch (e, stackTrace) {
      state = AsyncError(AppException.fromDio(e), stackTrace);
      return false;
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
      return false;
    }
  }

  /// Logs out on the server, then forgets the tokens and the user. The router
  /// then shows the login page.
  Future<void> logout() async {
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (refreshToken != null) {
      try {
        // The API only accepts `refreshToken` here: any other field is a 400.
        await _dio.post<void>(
          '/auth/logout',
          data: {'refreshToken': refreshToken},
        );
      } on DioException catch (e) {
        // Still log out on this device, even if the server can't be reached.
        debugPrint('Logout request failed: ${e.message}');
      }
    }
    await _storage.deleteAll();
    state = const AsyncData(null);
  }

  /// Login and register both answer `{accessToken, refreshToken, user}`.
  Future<void> _saveTokens(Map<String, dynamic> data) async {
    await _storage.write(
      key: 'access_token',
      value: data['accessToken'] as String,
    );
    await _storage.write(
      key: 'refresh_token',
      value: data['refreshToken'] as String,
    );
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, User?>(
  () => AuthController(),
);
