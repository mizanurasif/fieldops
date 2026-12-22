import 'package:fieldops/features/tasks/domain/task_status.dart';

/// One status change on a task: who changed which task, from what to what.
/// Feeds the dashboards' `recentActivity` and, later, the task timeline.
class TaskActivity {
  const TaskActivity({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.userId,
    required this.userName,
    required this.fromStatus,
    required this.toStatus,
    required this.note,
    required this.lat,
    required this.lng,
    required this.createdAt,
  });

  factory TaskActivity.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final task = json['task'] as Map<String, dynamic>;
    final from = json['fromStatus'] as String?;
    return TaskActivity(
      id: json['id'] as String,
      taskId: json['taskId'] as String,
      taskTitle: task['title'] as String,
      userId: json['userId'] as String,
      userName: user['name'] as String,
      fromStatus: from == null ? null : TaskStatus.fromJson(from),
      toStatus: TaskStatus.fromJson(json['toStatus'] as String),
      note: json['note'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }

  final String id;
  final String taskId;
  final String taskTitle;

  /// Who made the change. Can be the manager, e.g. when creating the task.
  final String userId;
  final String userName;

  /// Null on the first entry, when the task was created.
  final TaskStatus? fromStatus;
  final TaskStatus toStatus;
  final String? note;

  /// Where the user was (GPS) when they made the change, if it was sent.
  final double? lat;
  final double? lng;
  final DateTime createdAt;
}
