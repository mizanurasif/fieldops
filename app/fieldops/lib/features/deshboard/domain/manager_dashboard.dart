import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';

/// The answer of GET /dashboard/manager.
class ManagerDashboard {
  const ManagerDashboard({
    required this.statusCounts,
    required this.priorityCounts,
    required this.overdueCount,
    required this.completedLast7Days,
    required this.openIssueCount,
    required this.needsAttention,
  });

  factory ManagerDashboard.fromJson(Map<String, dynamic> json) {
    final statuses = json['statusCounts'] as Map<String, dynamic>;
    final priorities = json['priorityCounts'] as Map<String, dynamic>;
    return ManagerDashboard(
      statusCounts: {
        for (final s in TaskStatus.values) s: (statuses[s.json] as num?)?.toInt() ?? 0,
      },
      priorityCounts: {
        for (final p in Priority.values) p: (priorities[p.json] as num?)?.toInt() ?? 0,
      },
      overdueCount: json['overdueCount'] as int,
      completedLast7Days: json['completedLast7Days'] as int,
      openIssueCount: json['openIssueCount'] as int,
      needsAttention: (json['needsAttention'] as List)
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final Map<TaskStatus, int> statusCounts;
  final Map<Priority, int> priorityCounts;
  final int overdueCount;
  final int completedLast7Days;
  final int openIssueCount;
  final List<Task> needsAttention;
}

/// The fields of a task that the "Needs attention" card shows.
class AttentionTask {
  const AttentionTask({
    required this.id,
    required this.title,
    required this.priority,
    required this.dueAt,
    required this.assigneeName,
  });

  factory AttentionTask.fromJson(Map<String, dynamic> json) {
    return AttentionTask(
      id: json['id'] as String,
      title: json['title'] as String,
      priority: Priority.fromJson(json['priority'] as String),
      // The API sends UTC; toLocal() converts it to the phone's time zone.
      dueAt: DateTime.parse(json['dueAt'] as String).toLocal(),
      assigneeName: (json['assignee'] as Map<String, dynamic>)['name'] as String,
    );
  }

  final String id;
  final String title;
  final Priority priority;
  final DateTime dueAt;
  final String assigneeName;

  bool get isOverdue => dueAt.isBefore(DateTime.now());
}