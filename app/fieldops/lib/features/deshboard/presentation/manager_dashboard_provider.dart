import 'package:fieldops/features/deshboard/data/dashboard_repository.dart';
import 'package:fieldops/features/deshboard/domain/manager_dashboard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final managerDashboardProvider = FutureProvider.autoDispose<ManagerDashboard>((ref){
 return  ref.watch(dashboardRepositoryProvider).getManagerDashboard();
});