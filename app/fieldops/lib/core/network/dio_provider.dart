import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
  const storage = FlutterSecureStorage();
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );
  // Later: add the auth interceptor here (attaches the JWT, refreshes on 401).
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.read(key: 'access_token');
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },

      onResponse: (response, handler) {
        print('API Success: ${response.statusCode}');
        handler.next(response);
      },

      onError: (error, handler) {
        print('API Error: ${error.message}');
        handler.next(error);
      },
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});
