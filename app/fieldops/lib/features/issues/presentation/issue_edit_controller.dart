import 'dart:async';

import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/issues/data/issues_repository.dart';
import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/presentation/issue_details_provider.dart';
import 'package:fieldops/features/issues/presentation/issues_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Saves changes to an issue's text, category and severity. Its state is only
/// about the save itself: loading while the request runs, and an error if it
/// failed.
///
/// Separate from IssueUpdateController (acknowledge, assign, resolve), so an
/// error in the form doesn't also show up on the details page behind it.
class IssueEditController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Returns true when the changes were saved.
  Future<bool> save({
    required String issueId,
    required String title,
    required String description,
    required IssueCategory category,
    required IssueSeverity severity,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(issuesRepositoryProvider)
          .updateIssue(
            issueId,
            title: title,
            description: description,
            category: category,
            severity: severity,
          );
      if (!ref.mounted) return true;

      // These now show old data, so make them ask the server again.
      ref
        ..invalidate(issueDetailsProvider(issueId))
        ..invalidate(issuesProvider)
        ..invalidate(managerDashboardProvider);
      state = const AsyncData(null);
      return true;
    } catch (e, stackTrace) {
      if (ref.mounted) state = AsyncError(e, stackTrace);
      return false;
    }
  }
}

final issueEditControllerProvider =
    AsyncNotifierProvider.autoDispose<IssueEditController, void>(
      IssueEditController.new,
    );
