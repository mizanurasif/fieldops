import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the task list is filtered by. A null status means "All".
class TaskFilter {
  const TaskFilter({this.status, this.search = ''});

  final TaskStatus? status;
  final String search;
}

class TaskFilterNotifier extends Notifier<TaskFilter> {
  @override
  TaskFilter build() => const TaskFilter();

  void setStatus(TaskStatus? status) {
    state = TaskFilter(status: status, search: state.search);
  }

  void setSearch(String search) {
    state = TaskFilter(status: state.status, search: search.trim());
  }
}

final taskFilterProvider = NotifierProvider<TaskFilterNotifier, TaskFilter>(
  TaskFilterNotifier.new,
);