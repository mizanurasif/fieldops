import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The API's address. Set at build time from `env/dev.json`:
/// `flutter run --dart-define-from-file=env/dev.json`.
/// Falls back to the Android emulator's alias for the PC's localhost.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000',
);

/// The one Dio instance the whole app shares. Only repositories read it;
/// widgets never import Dio.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );
  // Later: add the auth interceptor here (attaches the JWT, refreshes on 401).
  ref.onDispose(dio.close);
  return dio;
});
