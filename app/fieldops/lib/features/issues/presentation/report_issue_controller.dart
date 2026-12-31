import 'dart:async';
import 'dart:typed_data';

import 'package:fieldops/features/attachments/data/attachments_repository.dart';
import 'package:fieldops/features/issues/data/issues_repository.dart';
import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/presentation/issues_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sends a new issue. Its state is only about the request itself: loading
/// while it runs, and an error if it failed.
class ReportIssueController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns null when the issue wasn't saved. Otherwise it returns how many
  /// photos failed to upload: 0 means everything worked.
  Future<int?> submit({
    required String title,
    required String description,
    required IssueCategory category,
    required IssueSeverity severity,
    String? taskId,
    List<Uint8List> photos = const [],
  }) async {
    state = const AsyncLoading();
    try {
      final issue = await ref
          .read(issuesRepositoryProvider)
          .createIssue(
            title: title,
            description: description,
            category: category,
            severity: severity,
            taskId: taskId,
          );
      if (!ref.mounted) return photos.length;
      final failedPhotos = await ref
          .read(attachmentsRepositoryProvider)
          .uploadIssuePhotos(issue.id, photos);
      if (!ref.mounted) return failedPhotos;

      // The lists are missing the new issue, so make them ask the server again.
      ref.invalidate(issuesProvider);
      state = const AsyncData(null);
      return failedPhotos;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return null;
    }
  }
}

final reportIssueControllerProvider =
    AsyncNotifierProvider.autoDispose<ReportIssueController, void>(
      ReportIssueController.new,
    );
