import 'package:fieldops/core/widgets/issue_chips.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:material_ui/material_ui.dart';

/// One issue in a list, as in the FieldOps UI design's issues inbox: a round
/// category icon, the title, a grey details line, then severity and status.
class IssueCard extends StatelessWidget {
  const IssueCard({
    required this.issue,
    this.showReporter = false,
    this.onTap,
    super.key,
  });

  final Issue issue;

  /// Opens the issue details screen.
  final VoidCallback? onTap;

  /// True when someone else reported it.
  final bool showReporter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (iconBackground, iconColor) = issue.severity.chipColors;
    final meta = [
      issue.category.label,
      if (showReporter) ?issue.reportedByName,
      ?issue.address,
    ].join(' · ');
    final assigneeName = issue.assigneeName;

    return Card(
      // Clips the tap ripple to the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: iconBackground,
                foregroundColor: iconColor,
                child: Icon(_categoryIcon(issue.category), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (assigneeName != null)
                      Text(
                        'Assigned to $assigneeName',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        IssueSeverityChip(severity: issue.severity),
                        IssueStatusChip(status: issue.status),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _categoryIcon(IssueCategory category) => switch (category) {
  IssueCategory.safety => Icons.warning_amber_rounded,
  IssueCategory.equipment => Icons.build_outlined,
  IssueCategory.access => Icons.lock_outline,
  IssueCategory.customer => Icons.person_outline,
  IssueCategory.other => Icons.more_horiz,
};
