import 'package:fieldops/features/deshboard/domain/employee_dashboard.dart';
import 'package:fieldops/features/deshboard/domain/manager_dashboard.dart';
import 'package:fieldops/features/deshboard/presentation/employee_dashboard_provider.dart';
import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';

/// Fixed dashboard data, so widget tests never call the API.
const testManagerDashboard = ManagerDashboard(
  statusCounts: {
    TaskStatus.pending: 3,
    TaskStatus.inProgress: 2,
    TaskStatus.completed: 5,
    TaskStatus.cancelled: 0,
  },
  priorityCounts: {
    Priority.low: 1,
    Priority.medium: 4,
    Priority.high: 3,
    Priority.urgent: 2,
  },
  overdueCount: 1,
  completedLast7Days: 4,
  openIssueCount: 2,
  needsAttention: [],
);

const testEmployeeDashboard = EmployeeDashboard(
  statusCounts: {
    TaskStatus.pending: 2,
    TaskStatus.inProgress: 1,
    TaskStatus.completed: 5,
    TaskStatus.cancelled: 0,
  },
  overdueCount: 0,
  completedLast7Days: 3,
  dueTodayCount: 1,
  nextDeadlines: [],
  recentActivity: [],
);

/// Add these to a ProviderScope's `overrides` to replace the API calls.
final fakeDashboardOverrides = [
  managerDashboardProvider.overrideWith((ref) async => testManagerDashboard),
  employeeDashboardProvider.overrideWith((ref) async => testEmployeeDashboard),
];
