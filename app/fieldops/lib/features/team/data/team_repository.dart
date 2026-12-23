import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/auth/domain/user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamRepository {
  TeamRepository(this._dio);
  final Dio _dio;

  /// GET /users: the active employees, by name. Managers only.
  Future<List<User>> getActiveEmployees() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users',
        queryParameters: {'limit': 50}, // The API's maximum.
      );
      return (response.data!['data'] as List)
          .cast<Map<String, dynamic>>()
          .where((json) => json['isActive'] as bool)
          .map(User.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(ref.watch(dioProvider)),
);
