import 'dart:async';
import 'dart:typed_data';

import 'package:fieldops/features/attachments/data/attachments_repository.dart';
import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TasksCreationProvider extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns null when the task wasn't saved. Otherwise it returns how many
  /// photos failed to upload: 0 means everything worked.
  Future<int?> submitTask({
    required String title,
    required String description,
    required Priority priority,
    required String locationName,
    required DateTime dueAt,
    required String assigneeId,
    double? lat,
    double? lng,
    List<Uint8List> photos = const [],
  }) async {
    state = const AsyncLoading();
    try {
      final task = await ref
          .read(tasksRepositoryProvider)
          .createTask(
            title: title,
            description: description,
            priority: priority,
            locationName: locationName,
            dueAt: dueAt,
            assigneeId: assigneeId,
          );
      if (!ref.mounted) return photos.length;
      final failedPhotos = await ref
          .read(attachmentsRepositoryProvider)
          .uploadTaskPhotos(task.id, photos);
      if (!ref.mounted) return failedPhotos;

      // The list and the dashboard are missing the new task, so make them ask
      // the server again.
      ref
        ..invalidate(tasksProvider)
        ..invalidate(managerDashboardProvider);
      state = const AsyncData(null);
      return failedPhotos;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return null;
    }
  }
}

final taskCreationControllerProvider =
    AsyncNotifierProvider.autoDispose<TasksCreationProvider, void>(
      TasksCreationProvider.new,
    );
