import 'package:fieldops/core/widgets/pill.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/domain/issue_status.dart';
import 'package:material_ui/material_ui.dart';

/// Severity pill, e.g. a light red "High". Colours from the FieldOps UI
/// design's issues inbox: LOW grey, MEDIUM orange, HIGH red.
class IssueSeverityChip extends StatelessWidget {
  const IssueSeverityChip({required this.severity, super.key});

  final IssueSeverity severity;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (severity) {
      IssueSeverity.low => (const Color(0xFFEEEEEE), const Color(0xFF424242)),
      IssueSeverity.medium => (
        const Color(0xFFFFF1E0),
        const Color(0xFFA84300),
      ),
      IssueSeverity.high => (const Color(0xFFFDECEC), const Color(0xFFB71C1C)),
    };
    return Pill(
      label: severity.label,
      background: background,
      foreground: foreground,
    );
  }
}

/// Status pill, e.g. a light green "Resolved". Colours from the FieldOps UI
/// design's issues inbox: OPEN red, ACKNOWLEDGED amber, RESOLVED green.
class IssueStatusChip extends StatelessWidget {
  const IssueStatusChip({required this.status, super.key});

  final IssueStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      IssueStatus.open => (const Color(0xFFFDECEC), const Color(0xFFB71C1C)),
      IssueStatus.acknowledged => (
        const Color(0xFFFFF4D6),
        const Color(0xFF7A4F00),
      ),
      IssueStatus.resolved => (
        const Color(0xFFE5F4E6),
        const Color(0xFF1B5E20),
      ),
    };
    return Pill(
      label: status.label,
      background: background,
      foreground: foreground,
    );
  }
}
