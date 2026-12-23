import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The logged-in employee's pending and in-progress tasks, for the "Link to a
/// task" menu. Separate from tasksProvider, which follows the Tasks tab's
/// filter and search.
final openTasksProvider = FutureProvider.autoDispose<List<Task>>(
  (ref) => ref.watch(tasksRepositoryProvider).getOpenTasks(),
);
