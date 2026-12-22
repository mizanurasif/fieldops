import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:material_ui/material_ui.dart';

/// "Open tasks by priority" card from the FieldOps UI design: one row per
/// priority with a label, a rounded progress bar and the count.
/// Counts are placeholders until the DashboardRepository exists.
class ManagerLineGraph extends StatelessWidget {
  ManagerLineGraph({required this.priorityCounts, super.key});
  final Map<Priority, int> priorityCounts;
  // Same order and colours as the design (UI guide's priority table).

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bars = [
      for (final p in [
        Priority.urgent,
        Priority.high,
        Priority.medium,
        Priority.low,
      ])
        (label: p.label, count: priorityCounts[p]!, color: p.color),
    ];
    final total = bars.fold(0, (sum, bar) => sum + bar.count);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      // Card: white background, 1 px border and 12 px corners from cardTheme.
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Open tasks by priority', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              for (final bar in bars)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(
                          bar.label,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // The bar: a grey track, with a coloured fill as wide as
                      // this priority's share of all open tasks.
                      Expanded(
                        child: Container(
                          height: 12,
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FractionallySizedBox(
                            widthFactor: total == 0 ? 0 : bar.count / total,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: bar.color,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 22,
                        child: Text(
                          '${bar.count}',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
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
