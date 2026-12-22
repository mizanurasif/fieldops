import 'package:dio/dio.dart';
import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/network/dio_provider.dart';
import 'package:fieldops/features/deshboard/domain/employee_dashboard.dart';
import 'package:fieldops/features/deshboard/domain/manager_dashboard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DashboardRepository {
  DashboardRepository(this._dio);
  final Dio _dio;

  Future<ManagerDashboard> getManagerDashboard() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/dashboard/manager',
      );
      return ManagerDashboard.fromJson(response.data!);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  Future<EmployeeDashboard> getEmployeeDashboard() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/dashboard/employee',
        // Becomes ?utcOffset=360 in Bangladesh, so the server's "due today"
        // means today on the phone's clock, not in UTC.
        queryParameters: {
          'utcOffset': DateTime.now().timeZoneOffset.inMinutes,
        },
      );
      return EmployeeDashboard.fromJson(response.data!);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(dioProvider)),
);
