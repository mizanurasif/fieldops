import 'dart:async';

import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TasksCreationProvider extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> submitTask({
    required String title,
    required String description,
    required Priority priority,
    required String locationName,
    required DateTime dueAt,
    required String assigneeId,
    double? lat,
    double? lng,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(tasksRepositoryProvider)
          .createTask(
            title: title,
            description: description,
            priority: priority,
            locationName: locationName,
            dueAt: dueAt,
            assigneeId: assigneeId,
          );
      if (!ref.mounted) return true;

      // The list and the dashboard are missing the new task, so make them ask
      // the server again.
      ref
        ..invalidate(tasksProvider)
        ..invalidate(managerDashboardProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return false;
    }
  }
}

final taskCreationControllerProvider =
    AsyncNotifierProvider.autoDispose<TasksCreationProvider, void>(
      TasksCreationProvider.new,
    );
