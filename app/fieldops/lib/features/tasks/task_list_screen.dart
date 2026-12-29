import 'dart:async';

import 'package:fieldops/core/widgets/app_bar/employee_app_bar.dart';
import 'package:fieldops/core/widgets/task_card.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/presentation/task_filter_status.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
            child: tasks.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error.toString()),
                    TextButton(
                      onPressed: () => ref.invalidate(tasksProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (tasks) => RefreshIndicator(
                onRefresh: () => ref.refresh(tasksProvider.future),
                child: tasks.isEmpty
                    ? ListView(
                        // A ListView, so pull-to-refresh still works when empty.
                        children: const [
                          SizedBox(height: 80),
                          Center(child: Text('No tasks found')),
                        ],
                      )
                    : _buildList(tasks, isManager, context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildList(List<Task> tasks, bool isManager, BuildContext context) {
  return ListView(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    children: [
      for (final task in tasks)
        Padding(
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
    ],
  );
}
