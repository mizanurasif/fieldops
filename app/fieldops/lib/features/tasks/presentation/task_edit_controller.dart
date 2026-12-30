import 'dart:async';

import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Saves a manager's changes to a task. Its state is only about the save
/// itself: loading while the request runs, and an error if it failed.
class TaskEditController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns the updated task, or null when the save failed. Leave out
  /// [dueAt] or [assigneeId] to keep the current one.
  Future<Task?> save({
    required String taskId,
    required String title,
    required String description,
    required Priority priority,
    required String locationName,
    DateTime? dueAt,
    String? assigneeId,
  }) async {
    state = const AsyncLoading();
    try {
      final task = await ref
          .read(tasksRepositoryProvider)
          .updateTask(
            taskId,
            title: title,
            description: description,
            priority: priority,
            locationName: locationName,
            dueAt: dueAt,
            assigneeId: assigneeId,
          );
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

final taskEditControllerProvider =
    AsyncNotifierProvider.autoDispose<TaskEditController, void>(
      TaskEditController.new,
    );
