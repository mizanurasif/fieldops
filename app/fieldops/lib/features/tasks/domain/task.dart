import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';

/// A task as the API sends it in lists: GET /tasks, and the dashboards'
/// `nextDeadlines` and `needsAttention`.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.dueAt,
    required this.locationName,
    required this.lat,
    required this.lng,
    required this.assigneeId,
    required this.assigneeName,
    required this.createdById,
    required this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    final assignee = json['assignee'] as Map<String, dynamic>;
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      status: TaskStatus.fromJson(json['status'] as String),
      priority: Priority.fromJson(json['priority'] as String),
      dueAt: _parseDate(json['dueAt'] as String),
      locationName: json['locationName'] as String?,
      // `num`, not `double`: JSON may send a whole number like 90 as an int.
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      assigneeId: json['assigneeId'] as String,
      assigneeName: assignee['name'] as String,
      createdById: json['createdById'] as String,
      completedAt: _parseOptionalDate(json['completedAt'] as String?),
      createdAt: _parseDate(json['createdAt'] as String),
      updatedAt: _parseDate(json['updatedAt'] as String),
    );
  }

  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final Priority priority;

  /// In the phone's time zone (the API sends UTC).
  final DateTime dueAt;
  final String? locationName;
  final double? lat;
  final double? lng;
  final String assigneeId;
  final String assigneeName;
  final String createdById;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Not finished and past its deadline. Same rule as the API's overdueCount.
  bool get isOverdue =>
      (status == TaskStatus.pending || status == TaskStatus.inProgress) &&
      dueAt.isBefore(DateTime.now());
}

DateTime _parseDate(String value) => DateTime.parse(value).toLocal();

DateTime? _parseOptionalDate(String? value) =>
    value == null ? null : _parseDate(value);
