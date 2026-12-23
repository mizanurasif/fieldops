import 'package:fieldops/features/issues/data/issues_repository.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One issue, by id. Loaded fresh each time its page opens.
final issueDetailsProvider = FutureProvider.autoDispose.family<Issue, String>(
  (ref, issueId) => ref.watch(issuesRepositoryProvider).getIssue(issueId),
);
