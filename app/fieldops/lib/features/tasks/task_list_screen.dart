import 'dart:async';

import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/widgets/app_bar/employee_app_bar.dart';
import 'package:fieldops/core/widgets/task_card.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/presentation/task_filter_status.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';

class TaskListScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  /// The three buttons. null = "All".
  static const _filters = [null, TaskStatus.pending, TaskStatus.completed];

  late final TextEditingController _searchController;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // Start with the saved search, so it is still there after navigating back.
    _searchController = TextEditingController(
      text: ref.read(taskFilterProvider).search,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Waits 400 ms after the last key press before searching, so typing
  /// "pump" sends one request instead of four.
  void _onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(taskFilterProvider.notifier).setSearch(text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tasks = ref.watch(tasksProvider);
    final selectedStatus = ref.watch(taskFilterProvider).status;
    final user = ref.watch(authControllerProvider).value;
    bool isManager = user?.isManager ?? false;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: EmployeeAppBar(title: 'My Task'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final status in _filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: TextButton(
                      style: TextButton.styleFrom(
                        side: const BorderSide(color: Colors.blue),
                        backgroundColor: status == selectedStatus
                            ? colors.primary
                            : colors.surface,
                      ),
                      onPressed: () => ref
                          .read(taskFilterProvider.notifier)
                          .setStatus(status),
                      child: Text(
                        status?.label ?? 'All',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: status == selectedStatus
                              ? colors.onPrimary
                              : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              // Throws all pages away; the list then asks for page 1 again.
              onRefresh: () async => ref.invalidate(tasksProvider),
              child: _buildList(tasks, isManager),
            ),
          ),
        ],
      ),
    );
  }

  /// A ListView.builder that also calls [TasksNotifier.fetchNextPage] when the
  /// user gets near the end, and shows the right widget for each state.
  Widget _buildList(PagingState<int, Task> tasks, bool isManager) {
    final fetchNextPage = ref.read(tasksProvider.notifier).fetchNextPage;

    return PagedListView<int, Task>(
      state: tasks,
      fetchNextPage: fetchNextPage,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      builderDelegate: PagedChildBuilderDelegate(
        itemBuilder: (context, task, index) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: TaskCard(
            title: task.title,
            location: task.locationName ?? 'No location',
            due: task.dueAt.toString(),
            priority: task.priority,
            status: task.status,
            isOverdue: task.isOverdue,
            onTap: () {
              isManager
                  ? context.push('/manager/tasks/${task.id}', extra: task)
                  : context.push('/employee/tasks/${task.id}', extra: task);
            },
          ),
        ),
        // Page 1 failed: there is nothing else to show.
        firstPageErrorIndicatorBuilder: (context, error) =>
            _LoadError(error: error, onRetry: fetchNextPage),
        // A later page failed: shown below the tasks that did load.
        newPageErrorIndicatorBuilder: (context, error) =>
            _LoadError(error: error, onRetry: fetchNextPage),
        noItemsFoundIndicatorBuilder: (context) =>
            const Center(child: Text('No tasks found')),
        noMoreItemsIndicatorBuilder: (context) => const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: Text('No more tasks')),
        ),
      ),
    );
  }
}

/// The error message with a Retry button.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            error is AppException
                ? error.message
                : 'Something went wrong. Please try again.',
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
