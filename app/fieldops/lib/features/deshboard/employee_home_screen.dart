import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/deadline_task_card.dart';
import 'package:fieldops/core/widgets/stat_card.dart';
import 'package:fieldops/core/widgets/task_card.dart';
import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/core/widgets/app_bar/employee_app_bar.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The employee's Home tab: a "due today" banner, three stat cards, today's
/// tasks, the next deadlines and a "Report an issue" button.
///
/// Stateful only for the two "See more" toggles. The sample data below is
/// replaced by the fake TaskRepository later.
class EmployeeHomeScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  // Fixed for now. The logged-in user's name comes with auth later.
  static const _employeeName = 'Asif';

  // How many cards each section shows before "See more" is tapped.
  static const _collapsedCount = 2;

  static const _todayTasks = [
    (
      title: 'Fix water pump, Block C',
      location: 'Mirpur 10',
      due: 'Today 9:00 AM',
      priority: Priority.urgent,
      status: TaskStatus.inProgress,
      isOverdue: true,
    ),
    (
      title: 'Replace street light, Road 12',
      location: 'Dhanmondi',
      due: 'Today 1:00 PM',
      priority: Priority.high,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
    (
      title: 'Inspect generator room',
      location: 'Gulshan 2',
      due: 'Today 4:30 PM',
      priority: Priority.medium,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
    (
      title: 'Replace street light, Road 12',
      location: 'Dhanmondi',
      due: 'Today 1:00 PM',
      priority: Priority.high,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
    (
      title: 'Inspect generator room',
      location: 'Gulshan 2',
      due: 'Today 4:30 PM',
      priority: Priority.medium,
      status: TaskStatus.pending,
      isOverdue: false,
    ),
  ];

  static const _nextDeadlines = [
    (
      title: 'Paint boundary wall',
      due: 'Tomorrow 10:00 AM',
      priority: Priority.low,
    ),
    (
      title: 'Check fire extinguishers',
      due: 'Mon 2:00 PM',
      priority: Priority.high,
    ),
    (
      title: 'Clean water tank, Block A',
      due: 'Wed 11:00 AM',
      priority: Priority.medium,
    ),
    (
      title: 'Check fire extinguishers',
      due: 'Mon 2:00 PM',
      priority: Priority.high,
    ),
    (
      title: 'Clean water tank, Block A',
      due: 'Wed 11:00 AM',
      priority: Priority.medium,
    ),
  ];

  bool _showAllToday = false;
  bool _showAllDeadlines = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final visibleToday = _showAllToday
        ? _todayTasks
        : _todayTasks.take(_collapsedCount);
    final visibleDeadlines = _showAllDeadlines
        ? _nextDeadlines
        : _nextDeadlines.take(_collapsedCount);

    // No bottomNavigationBar here: EmployeeShell draws it around this screen.
    return Scaffold(
      appBar: const EmployeeAppBar(title: "Good Morning, Rahim"),
      backgroundColor: colors.surface,
      // One ListView for the whole page. The sections below are spread into
      // it (never a ListView inside a ListView: that has unbounded height).
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. "Due today" banner.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.today, color: colors.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'You have ${_todayTasks.length} tasks due today',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Three stat cards. IntrinsicHeight + stretch gives all three
          // the height of the tallest one.
          const IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatCard(
                    value: 2,
                    label: 'Pending',
                    icon: Icons.pending_actions,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    value: 1,
                    label: 'In progress',
                    icon: Icons.autorenew,
                    color: Color(0xFF6A4FB3),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    value: 5,
                    label: 'Done',
                    icon: Icons.check_circle_outline,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 3. Today's tasks.
          _SectionHeader(
            title: "Today's tasks",
            expanded: _showAllToday,
            onToggle: () => setState(() => _showAllToday = !_showAllToday),
          ),
          for (final task in visibleToday)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TaskCard(
                title: task.title,
                location: task.location,
                due: task.due,
                priority: task.priority,
                status: task.status,
                isOverdue: task.isOverdue,
              ),
            ),

          // 4. Next deadlines: a slimmer card, just title, due and priority.
          _SectionHeader(
            title: 'Next deadlines',
            expanded: _showAllDeadlines,
            onToggle: () =>
                setState(() => _showAllDeadlines = !_showAllDeadlines),
          ),
          for (final task in visibleDeadlines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: DeadlineTaskCard(
                  title: task.title,
                  employeeName: "",
                  due: task.due,
                  priority: task.priority,
                ),
              ),
            ),
          const SizedBox(height: 16),

          // 5. Report an issue. Opens the Issues tab until the report form
          // (/employee/issues/new) exists.
          FilledButton.icon(
            onPressed: () => context.goNamed(RouteNames.employeeIssues),
            icon: const Icon(Icons.report_problem_outlined),
            label: const Text('Report an issue'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}

/// A section title on the left and a "See more" / "See less" button on the
/// right.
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
