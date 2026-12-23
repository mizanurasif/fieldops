import 'dart:async';

import 'package:fieldops/features/deshboard/presentation/employee_dashboard_provider.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/presentation/open_tasks_provider.dart';
import 'package:fieldops/features/tasks/presentation/task_activity_provider.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Saves a status change. Its state is only about the save itself: loading
/// while the request runs, and an error if it failed.
class TaskStatusController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns the updated task, or null when the save failed.
  Future<Task?> save({
    required String taskId,
    required TaskStatus status,
    String note = '',
  }) async {
    state = const AsyncLoading();
    try {
      final task = await ref
          .read(tasksRepositoryProvider)
          .updateStatus(taskId, status: status, note: note);
      if (!ref.mounted) return task;

      // These now show old data, so make them ask the server again.
      ref
        ..invalidate(tasksProvider)
        ..invalidate(openTasksProvider)
        ..invalidate(taskActivityProvider(taskId))
        ..invalidate(employeeDashboardProvider);
      state = const AsyncData(null);
      return task;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return null;
    }
  }
}

final taskStatusControllerProvider =
    AsyncNotifierProvider.autoDispose<TaskStatusController, void>(
      TaskStatusController.new,
    );
