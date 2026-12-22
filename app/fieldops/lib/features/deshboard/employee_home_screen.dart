import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/app_bar/employee_app_bar.dart';
import 'package:fieldops/core/widgets/stat_card.dart';
import 'package:fieldops/core/widgets/task_card.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/deshboard/domain/employee_dashboard.dart';
import 'package:fieldops/features/deshboard/presentation/employee_dashboard_provider.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The employee's Home tab: a "due today" banner, three stat cards, the next
/// deadlines and a "Report an issue" button. All numbers come from
/// GET /dashboard/employee.
///
/// Stateful only for the "See more" toggle.
class EmployeeHomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends ConsumerState<EmployeeHomeScreen> {
  // How many cards "Next deadlines" shows before "See more" is tapped.
  static const _collapsedCount = 2;

  bool _showAllDeadlines = false;

  @override
  Widget build(BuildContext context) {
    final dashboardAsync = ref.watch(employeeDashboardProvider);
    // The logged-in user's name, from the login response.
    final name = ref.watch(authControllerProvider).value?.name ?? '';

    // No bottomNavigationBar here: EmployeeShell draws it around this screen.
    return Scaffold(
      appBar: EmployeeAppBar(title: '${_greeting()}, $name'),
      backgroundColor: Theme.of(context).colorScheme.surface,
      // .when picks what to show for each state of the request.
      body: dashboardAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(employeeDashboardProvider),
        ),
        data: (dashboard) => RefreshIndicator(
          // Pull down to fetch again. Awaiting .future keeps the spinner
          // visible until the new data arrives.
          onRefresh: () => ref.refresh(employeeDashboardProvider.future),
          child: _buildList(dashboard),
        ),
      ),
    );
  }

  Widget _buildList(EmployeeDashboard dashboard) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final deadlines = dashboard.nextDeadlines;
    final visibleDeadlines = _showAllDeadlines
        ? deadlines
        : deadlines.take(_collapsedCount);

    // One ListView for the whole page. The sections below are spread into
    // it (never a ListView inside a ListView: that has unbounded height).
    return ListView(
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
                  _dueTodayText(dashboard.dueTodayCount),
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
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  value: dashboard.statusCounts[TaskStatus.pending] ?? 0,
                  label: 'Pending',
                  icon: Icons.pending_actions,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  value: dashboard.statusCounts[TaskStatus.inProgress] ?? 0,
                  label: 'In progress',
                  icon: Icons.autorenew,
                  color: const Color(0xFF6A4FB3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  value: dashboard.completedLast7Days,
                  label: 'Done (7 days)',
                  icon: Icons.check_circle_outline,
                  color: const Color(0xFF2E7D32),
                ),
              ),
            ],
          ),
        ),

        // Only shown when something is late.
        if (dashboard.overdueCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.error),
                const SizedBox(width: 8),
                Text(
                  '${dashboard.overdueCount} overdue',
                  style: TextStyle(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),

        // 3. Next deadlines (the API sends up to 3).
        _SectionHeader(
          title: 'Next deadlines',
          expanded: _showAllDeadlines,
          // No button when every card already fits.
          onToggle: deadlines.length > _collapsedCount
              ? () => setState(() => _showAllDeadlines = !_showAllDeadlines)
              : null,
        ),
        if (deadlines.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No upcoming deadlines'),
          ),
        for (final task in visibleDeadlines)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TaskCard(
              title: task.title,
              location: task.locationName ?? 'No location',
              due: _formatDue(task.dueAt),
              priority: task.priority,
              status: task.status,
              isOverdue: task.isOverdue,
            ),
          ),
        const SizedBox(height: 16),

        // 4. Report an issue. Opens the Issues tab until the report form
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
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _dueTodayText(int count) => switch (count) {
    0 => 'Nothing due today',
    1 => 'You have 1 task due today',
    _ => 'You have $count tasks due today',
  };

  /// "Today 1:00 PM", "Tomorrow 9:30 AM" or "24/12 10:00 AM".
  String _formatDue(DateTime due) {
    final time = TimeOfDay.fromDateTime(due).format(context);
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    if (sameDay(due, now)) return 'Today $time';
    if (sameDay(due, tomorrow)) return 'Tomorrow $time';
    return '${due.day}/${due.month} $time';
  }
}

/// Shown when the request fails: the error message and a Retry button.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

/// A section title on the left and a "See more" / "See less" button on the
/// right. The button is hidden when [onToggle] is null.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.expanded,
    required this.onToggle,
  });

  final String title;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (onToggle != null)
          TextButton(
            onPressed: onToggle,
            child: Text(expanded ? 'See less' : 'See more'),
          )
        else
          // Same height as the button, so the layout doesn't jump.
          const SizedBox(height: 48),
      ],
    );
  }
}
