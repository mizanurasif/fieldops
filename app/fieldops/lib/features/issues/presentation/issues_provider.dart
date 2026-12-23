import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/issues/data/issues_repository.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_scope.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The issue list for one of the three options.
final issuesProvider = FutureProvider.autoDispose
    .family<List<Issue>, IssueScope>((ref, scope) async {
      // select: reload only when a different user logs in.
      final myId = ref.watch(
        authControllerProvider.select((auth) => auth.value?.id),
      );
      if (myId == null) return []; // Logged out.

      final repository = ref.watch(issuesRepositoryProvider);
      return switch (scope) {
        IssueScope.all => repository.getIssues(),
        IssueScope.reportedByMe => repository.getIssues(reportedById: myId),
        IssueScope.assignedToMe => repository.getIssues(assigneeId: myId),
      };
    });
