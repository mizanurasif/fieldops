import 'package:fieldops/features/deshboard/data/dashboard_repository.dart';
import 'package:fieldops/features/deshboard/domain/employee_dashboard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final employeeDashboardProvider = FutureProvider.autoDispose<EmployeeDashboard>((ref){
 return  ref.watch(dashboardRepositoryProvider).getEmployeeDashboard();
});