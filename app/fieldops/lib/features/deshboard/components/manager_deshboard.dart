import 'package:fieldops/core/widgets/stat_card.dart';
import 'package:fieldops/features/deshboard/domain/manager_dashboard.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:material_ui/material_ui.dart';

/// The manager dashboard's 2×2 grid of task counts.
/// The numbers are placeholders until the DashboardRepository exists (Step 7).
class ManagerDeshboard extends StatelessWidget {
  const new({required this.dashboard, super.key});
  final ManagerDashboard dashboard;
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Expanded splits each row's width equally between its two cards.
          // IntrinsicHeight makes both cards in a row as tall as the taller one.
          // Basically IntrinsicHeight/IntrinsicWidth  allow their child widget to determine their own height or width respectively based on their intrinsic dimensions.
          //The intrinsic dimensions of a widget are the minimum height and width required by the widget to render its content without overflowing. For example, the intrinsic height of a Text widget is the height required to display the text without any overflow.
          //When an IntrinsicHeight widget is used as a parent of its child, it sets its height to the maximum intrinsic height of its child. This can be useful in situations where you want to make sure that multiple widgets within a column have the same height.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatCard(
                    value: dashboard.statusCounts[TaskStatus.pending]!,
                    label: 'Pending',
                    icon: Icons.schedule,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    value: dashboard.statusCounts[TaskStatus.inProgress]!,
                    label: 'In progress',
                    icon: Icons.autorenew,
                    color: colorScheme.tertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatCard(
                    value: dashboard.completedLast7Days,
                    label: 'Done this week',
                    icon: Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    value: dashboard.overdueCount,
                    label: 'Overdue',
                    icon: Icons.warning_amber_rounded,
                    color: colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
