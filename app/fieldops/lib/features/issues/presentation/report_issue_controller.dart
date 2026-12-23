import 'dart:async';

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

  /// Returns true when the issue was saved.
  Future<bool> submit({
    required String title,
    required String description,
    required IssueCategory category,
    required IssueSeverity severity,
    String? taskId,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(issuesRepositoryProvider)
          .createIssue(
            title: title,
            description: description,
            category: category,
            severity: severity,
            taskId: taskId,
          );
      if (!ref.mounted) return true;

      // The lists are missing the new issue, so make them ask the server again.
      ref.invalidate(issuesProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return false;
    }
  }
}

final reportIssueControllerProvider =
    AsyncNotifierProvider.autoDispose<ReportIssueController, void>(
      ReportIssueController.new,
    );
