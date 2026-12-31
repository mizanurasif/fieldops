import 'dart:async';
import 'dart:typed_data';

import 'package:fieldops/features/attachments/data/attachments_repository.dart';
import 'package:fieldops/features/attachments/presentation/attachment_providers.dart';
import 'package:fieldops/features/deshboard/presentation/employee_dashboard_provider.dart';
import 'package:fieldops/features/tasks/data/tasks_repository.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/presentation/open_tasks_provider.dart';
import 'package:fieldops/features/tasks/presentation/task_activity_provider.dart';
import 'package:fieldops/features/tasks/presentation/tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The updated task, and how many of its new photos failed to upload.
typedef TaskUpdateResult = ({Task task, int failedPhotos});

/// Saves a status change. Its state is only about the save itself: loading
/// while the request runs, and an error if it failed.
class TaskStatusController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns null when the status wasn't saved.
  Future<TaskUpdateResult?> save({
    required String taskId,
    required TaskStatus status,
    String note = '',
    List<Uint8List> photos = const [],
  }) async {
    state = const AsyncLoading();
    try {
      final task = await ref
          .read(tasksRepositoryProvider)
          .updateStatus(taskId, status: status, note: note);
      if (!ref.mounted) return (task: task, failedPhotos: photos.length);
      final failedPhotos = await ref
          .read(attachmentsRepositoryProvider)
          .uploadTaskPhotos(taskId, photos);
      final result = (task: task, failedPhotos: failedPhotos);
      if (!ref.mounted) return result;

      // These now show old data, so make them ask the server again.
      ref
        ..invalidate(tasksProvider)
        ..invalidate(openTasksProvider)
        ..invalidate(taskActivityProvider(taskId))
        ..invalidate(employeeDashboardProvider);
      if (photos.isNotEmpty) ref.invalidate(taskPhotosProvider(taskId));
      state = const AsyncData(null);
      return result;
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
