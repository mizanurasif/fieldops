import 'dart:async';

import 'package:fieldops/features/deshboard/presentation/manager_dashboard_provider.dart';
import 'package:fieldops/features/issues/data/issues_repository.dart';
import 'package:fieldops/features/issues/domain/issue_status.dart';
import 'package:fieldops/features/issues/presentation/issue_details_provider.dart';
import 'package:fieldops/features/issues/presentation/issues_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Acknowledges, assigns and resolves an issue. Its state is only about the
/// request itself: loading while it runs, and an error if it failed.
class IssueUpdateController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> acknowledge(String issueId) =>
      _update(issueId, status: IssueStatus.acknowledged);

  Future<bool> resolve(String issueId) =>
      _update(issueId, status: IssueStatus.resolved);

  Future<bool> assign(String issueId, {required String assigneeId}) =>
      _update(issueId, assigneeId: assigneeId);

  /// Returns true when the change was saved.
  Future<bool> _update(
    String issueId, {
    IssueStatus? status,
    String? assigneeId,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(issuesRepositoryProvider)
          .updateIssue(issueId, status: status, assigneeId: assigneeId);
      if (!ref.mounted) return true;

      // These now show old data, so make them ask the server again. The
      // manager's dashboard counts the open issues.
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

final issueUpdateControllerProvider =
    AsyncNotifierProvider.autoDispose<IssueUpdateController, void>(
      IssueUpdateController.new,
    );
