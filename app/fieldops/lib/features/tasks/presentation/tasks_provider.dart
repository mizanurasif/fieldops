import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/task_filter_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final tasksProvider = FutureProvider<List<Task>>((ref) {
  final filter = ref.watch(taskFilterProvider);
  return ref
      .watch(tasksRepositoryProvider)
      .getTasks(status: filter.status, search: filter.search);
});
