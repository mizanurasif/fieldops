import 'dart:async';

import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cancels a task. Its state is only about the request itself: loading while
/// it runs, and an error if it failed.
class TaskCancelController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns the cancelled task, or null when the request failed.
  Future<Task?> cancel(String taskId) async {
    state = const AsyncLoading();
    try {
      final task = await ref.read(tasksRepositoryProvider).cancelTask(taskId);
      if (!ref.mounted) return task;

      // These now show old data, so make them ask the server again.
      ref
        ..invalidate(tasksProvider)
        ..invalidate(managerDashboardProvider);
      state = const AsyncData(null);
      return task;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return null;
    }
  }
}

final taskCancelControllerProvider =
    AsyncNotifierProvider.autoDispose<TaskCancelController, void>(
      TaskCancelController.new,
    );
