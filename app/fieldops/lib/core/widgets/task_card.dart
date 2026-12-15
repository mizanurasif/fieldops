import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:material_ui/material_ui.dart';

/// One task in a list, as in the FieldOps UI design's "My tasks" screen:
/// a priority-coloured left edge, title + priority chip, location and due
/// time, then the status badge (and OVERDUE when late).
///
/// Takes plain fields for now. Once the Task model exists, the list screens
/// pass its fields in.
class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.title,
    required this.location,
    required this.due,
    required this.priority,
    required this.status,
    this.isOverdue = false,
    this.onTap,
    super.key,
  });

  final String title;
  final String location;

  /// Already formatted, e.g. "Today 9:00 AM".
  final String due;
  final Priority priority;
  final TaskStatus status;
  final bool isOverdue;

  /// Opens the task detail screen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metaColor = colors.onSurfaceVariant;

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
                      Row(
                        children: [
                          Flexible(
                            child: _Meta(
                              icon: Icons.location_on_outlined,
                              text: location,
                              color: metaColor,
                            ),
                          ),
                          const SizedBox(width: 14),
                          _Meta(
                            icon: Icons.schedule,
                            text: due,
                            color: metaColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          StatusBadge(status: status),
                          if (isOverdue) ...[
                            const SizedBox(width: 8),
                            const OverdueBadge(),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [PriorityChip(priority: priority)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small grey icon + text pair, e.g. the location or the due time.
class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ),
      ],
    );
  }
}
