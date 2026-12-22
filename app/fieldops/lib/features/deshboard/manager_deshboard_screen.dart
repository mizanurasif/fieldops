import 'package:fieldops/core/widgets/app_bar/manager_app_bar.dart';
import 'package:fieldops/features/deshboard/components/manager_deshboard.dart';
import 'package:fieldops/features/deshboard/components/manager_line_graph.dart';
import 'package:fieldops/features/deshboard/components/manager_pie_chart.dart';
import 'package:fieldops/core/widgets/deadline_task_card.dart';
import 'package:fieldops/features/deshboard/domain/manager_dashboard.dart';
import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ManageDeshboardScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ManageDeshboardScreen> createState() => _ManageDeshboardScreenState();
}

class _ManageDeshboardScreenState extends ConsumerState<ManageDeshboardScreen> {

  static const _collapsedCount = 2;
  bool _showAllDeadlines = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;   
    final dashboardAsync = ref.watch(managerDashboardProvider);
    return Scaffold(
      appBar: ManagerAppBar(),
      backgroundColor: colorScheme.surface,
      // ListView, not Column: the cards and two charts are taller than a phone
      // screen, and a Column can't scroll (it would overflow instead).
      body:  dashboardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error.toString()),
              TextButton(
                onPressed: () => ref.invalidate(managerDashboardProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (dashboard) => RefreshIndicator(
          // throw away the cached result and fetch again
          // Pull down to fetch again. Awaiting .future keeps the spinner
          // visible until the new data arrives.
          onRefresh: () => ref.refresh(managerDashboardProvider.future),
          child: _buildList(dashboard),
        ),
      ),
    );
  }

 Widget _buildList(ManagerDashboard dashboard) {
    final tasks = dashboard.needsAttention;
    final visible = _showAllDeadlines ? tasks : tasks.take(_collapsedCount).toList();

    return ListView(
      children: [
        ManagerDeshboard(dashboard: dashboard),
        ManagerPieChart(statusCounts: dashboard.statusCounts),
        ManagerLineGraph(priorityCounts: dashboard.priorityCounts),
        _SectionHeader(
          title: 'Needs Attention',
          expanded: _showAllDeadlines,
          onToggle: () => setState(() => _showAllDeadlines = !_showAllDeadlines),
        ),
        if (tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Nothing urgent or overdue 🎉'),
          ),
        ...visible.map(
          (task) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: DeadlineTaskCard(
              title: task.title,
              employeeName: task.assigneeName,
              due: _formatDue(task.dueAt),
              priority: task.priority,
              isOverdue: task.isOverdue,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDue(DateTime d) {
    final time = TimeOfDay.fromDateTime(d).format(context);
    final now = DateTime.now();
    final isToday = d.year == now.year && d.month == now.month && d.day == now.day;
    return isToday ? 'Today $time' : '${d.day}/${d.month} $time';
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.expanded,
    required this.onToggle,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton(
          onPressed: onToggle,
          child: Text(expanded ? 'See less' : 'See more'),
        ),
      ],
    );
  }
}