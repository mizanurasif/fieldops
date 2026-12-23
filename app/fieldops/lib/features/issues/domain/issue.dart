import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/domain/issue_status.dart';

/// A problem an employee reported from the field. Matches the API's `Issue`
/// (api/src/issues/entities/issue.entity.ts) field for field.
///
/// Photos and files are not here: they are separate attachments linked by
/// the issue's id.
class Issue {
  const Issue({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.status,
    required this.lat,
    required this.lng,
    required this.address,
    required this.taskId,
    required this.reportedById,
    this.reportedByName,
    this.assigneeId,
    this.assigneeName,
    required this.resolvedById,
    this.resolvedByName,
    required this.resolvedAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Builds an issue from one item of the API's JSON response.
  factory Issue.fromJson(Map<String, dynamic> json) {
    return Issue(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: IssueCategory.fromJson(json['category'] as String),
      severity: IssueSeverity.fromJson(json['severity'] as String),
      status: IssueStatus.fromJson(json['status'] as String),
      // JSON has one number type: 51 arrives as an int, 51.5 as a double.
      // `num` accepts both, then toDouble() makes it a double.
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      address: json['address'] as String?,
      taskId: json['taskId'] as String?,
      reportedById: json['reportedById'] as String,
      reportedByName:
          (json['reportedBy'] as Map<String, dynamic>?)?['name'] as String?,
      assigneeId: json['assigneeId'] as String?,
      assigneeName:
          (json['assignee'] as Map<String, dynamic>?)?['name'] as String?,
      resolvedById: json['resolvedById'] as String?,
      resolvedByName:
          (json['resolvedBy'] as Map<String, dynamic>?)?['name'] as String?,
      // Dates arrive as ISO 8601 strings in UTC, e.g. "2026-12-14T10:00:00.000Z".
      resolvedAt: _parseDate(json['resolvedAt'] as String?),
      createdAt: _parseDate(json['createdAt'] as String?),
      updatedAt: _parseDate(json['updatedAt'] as String?),
    );
  }

  final String id;
  final String title;
  final String description;
  final IssueCategory category;
  final IssueSeverity severity;

  /// Open → acknowledged → resolved. A manager changes it; the assignee may
  /// only set resolved.
  final IssueStatus status;

  /// Where the reporter was (GPS) when reporting. Null if location permission
  /// was denied.
  final double? lat;
  final double? lng;

  /// Readable address, e.g. "King Street, London EC2V". The user can edit it.
  final String? address;

  /// The task this issue is about, if any. Null for a standalone issue.
  final String? taskId;

  /// The employee (user id) who reported the issue.
  final String reportedById;

  /// The reporter's name. The API sends it as `reportedBy: {id, name}`.
  final String? reportedByName;

  /// Who has to fix it (user id and name). Null until a manager assigns
  /// someone.
  final String? assigneeId;
  final String? assigneeName;

  /// Who resolved it (user id and name): a manager or the assignee. Null until
  /// it is resolved.
  final String? resolvedById;
  final String? resolvedByName;

  /// When it was resolved. Null until it is resolved.
  final DateTime? resolvedAt;

  /// Null for now: the /issues endpoints don't send these two yet.
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// True when the issue has GPS coordinates and can be shown on a map.
  bool get hasLocation => lat != null && lng != null;

  /// The JSON the API uses for an issue. Useful in tests and for caching.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category.toJson(),
    'severity': severity.toJson(),
    'status': status.toJson(),
    'lat': lat,
    'lng': lng,
    'address': address,
    'taskId': taskId,
    'reportedById': reportedById,
    if (reportedByName != null)
      'reportedBy': {'id': reportedById, 'name': reportedByName},
    'assigneeId': assigneeId,
    if (assigneeName != null)
      'assignee': {'id': assigneeId, 'name': assigneeName},
    'resolvedById': resolvedById,
    if (resolvedByName != null)
      'resolvedBy': {'id': resolvedById, 'name': resolvedByName},
    'resolvedAt': resolvedAt?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  static DateTime? _parseDate(String? value) =>
      value == null ? null : DateTime.parse(value);

  @override
  String toString() => 'Issue($id, $title, ${status.json})';
}
