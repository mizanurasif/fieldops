import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:material_ui/material_ui.dart';

/// One task in a list, as in the FieldOps UI design's "My tasks" screen:
/// a priority-coloured left edge, title + priority chip, location and due
/// time, then the status badge (and OVERDUE when late).
///
/// Takes plain fields for now. Once the Task model exists, the list screens
/// pass its fields in.
class DeadlineTaskCard extends StatelessWidget {
  const DeadlineTaskCard({
    required this.title,
    required this.employeeName,
    required this.due,
    required this.priority,
    this.isOverdue = false,
    this.onTap,
    super.key,
  });

  final String title;
  final String employeeName;

  /// Already formatted, e.g. "Today 9:00 AM".
  final String due;
  final Priority priority;
  final bool isOverdue;

  /// Opens the task detail screen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metaStyle = TextStyle(fontSize: 13, color: colors.onSurfaceVariant);

    // Card: white background, grey border and 12 px corners from cardTheme.
    return Card(
      // Clips the coloured edge and the tap ripple to the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        // IntrinsicHeight lets the 4 px edge stretch to the card's height.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 4, color: priority.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Flexible + ellipsis: a long name shrinks to "Md Mizan…"
                      // instead of overflowing the card.
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              employeeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: metaStyle,
                            ),
                          ),
                          Text(' · ', style: metaStyle),
                          Flexible(
                            child: Text(
                              due,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: metaStyle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
              if (isOverdue)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [OverdueBadge()],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
