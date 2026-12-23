import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task_activity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One task's status history. autoDispose drops it when the page closes, so
/// opening the page again asks the server again.
final taskActivityProvider = FutureProvider.autoDispose
    .family<List<TaskActivity>, String>(
      (ref, taskId) => ref.watch(tasksRepositoryProvider).getActivity(taskId),
    );
