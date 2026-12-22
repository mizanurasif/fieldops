import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_activity.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';

/// The answer of GET /dashboard/employee. Covers only the user's own tasks.
class EmployeeDashboard {
  const EmployeeDashboard({
    required this.statusCounts,
    required this.overdueCount,
    required this.completedLast7Days,
    required this.dueTodayCount,
    required this.nextDeadlines,
    required this.recentActivity,
  });

  factory EmployeeDashboard.fromJson(Map<String, dynamic> json) {
    final statuses = json['statusCounts'] as Map<String, dynamic>;
    return EmployeeDashboard(
      statusCounts: {
        for (final s in TaskStatus.values)
          s: (statuses[s.json] as num?)?.toInt() ?? 0,
      },
      overdueCount: json['overdueCount'] as int,
      completedLast7Days: json['completedLast7Days'] as int,
      dueTodayCount: json['dueTodayCount'] as int,
      nextDeadlines: (json['nextDeadlines'] as List<dynamic>)
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentActivity: (json['recentActivity'] as List<dynamic>)
          .map((e) => TaskActivity.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Every status is present, with 0 when the user has no tasks in it.
  final Map<TaskStatus, int> statusCounts;

  /// Not finished and past the deadline.
  final int overdueCount;

  /// Completed in the last 7 × 24 hours.
  final int completedLast7Days;

  /// Unfinished tasks due today, in the phone's time zone.
  final int dueTodayCount;

  /// The next 3 unfinished tasks, earliest first. Overdue ones are not here.
  final List<Task> nextDeadlines;

  /// The 10 latest status changes on the user's tasks, newest first.
  final List<TaskActivity> recentActivity;
}
