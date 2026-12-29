import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/tasks/domain/task.dart';

/// One task in a list, as in the FieldOps UI design's "My tasks" screen:
/// a priority-coloured left edge, title + priority chip, location and due
/// time, then the status badge (and OVERDUE when late).
///
/// Takes plain fields for now. Once the Task model exists, the list screens
/// pass its fields in.
class DeadlineTaskCard extends StatelessWidget {
  const DeadlineTaskCard({required this.task, super.key});
  final Task task;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final metaStyle = TextStyle(fontSize: 13, color: colors.onSurfaceVariant);

    // Card: white background, grey border and 12 px corners from cardTheme.
    return Card(
      // Clips the coloured edge and the tap ripple to the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          context.push('/manager/tasks/${task.id}', extra: task);
        },
        // IntrinsicHeight lets the 4 px edge stretch to the card's height.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 4, color: task.priority.color),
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
                              task.title,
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
                              task.assigneeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: metaStyle,
                            ),
                          ),
                          Text(' · ', style: metaStyle),
                          Flexible(
                            child: Text(
                              _formatDue(task.dueAt, context),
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
              if (task.isOverdue)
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

  String _formatDue(DateTime d, BuildContext context) {
    final time = TimeOfDay.fromDateTime(d).format(context);
    final now = DateTime.now();
    final isToday =
        d.year == now.year && d.month == now.month && d.day == now.day;
    return isToday ? 'Today $time' : '${d.day}/${d.month} $time';
  }
}
