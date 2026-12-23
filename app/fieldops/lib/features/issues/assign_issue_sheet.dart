import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/presentation/issue_update_controller.dart';
import 'package:fieldops/features/team/presentation/active_employees_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Slides up a list of people who can solve [issue]: the manager themselves,
/// then the employees. Tapping one assigns the issue and closes the sheet.
Future<void> showAssignIssueSheet(BuildContext context, Issue issue) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useRootNavigator: true, // Covers the bottom nav bar too.
    builder: (context) => _AssignIssueSheet(issue: issue),
  );
}

class _AssignIssueSheet extends ConsumerWidget {
  const _AssignIssueSheet({required this.issue});

  final Issue issue;

  Future<void> _assign(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) async {
    final saved = await ref
        .read(issueUpdateControllerProvider.notifier)
        .assign(issue.id, assigneeId: userId);
    // On failure the sheet stays open and shows the error.
    if (saved && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authControllerProvider).value;
    final employees = ref.watch(activeEmployeesProvider);
    final update = ref.watch(issueUpdateControllerProvider);

    Widget personTile(String id, String name) => ListTile(
      leading: const Icon(Icons.person_outline),
      title: Text(name),
      trailing: id == issue.assigneeId ? const Icon(Icons.check) : null,
      enabled: !update.isLoading,
      onTap: () => _assign(context, ref, id),
    );

    return ListView(
      shrinkWrap: true, // Only as tall as its rows, up to the sheet's limit.
      children: [
        const ListTile(
          title: Text(
            'Who will solve this?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
        ),
        if (update.hasError && !update.isLoading)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              _messageFor(update.error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (me != null) personTile(me.id, 'Me (${me.name})'),
        const Divider(),
        ...employees.when(
          loading: () => [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (error, _) => [
            ListTile(
              title: Text(_messageFor(error)),
              trailing: TextButton(
                onPressed: () => ref.invalidate(activeEmployeesProvider),
                child: const Text('Retry'),
              ),
            ),
          ],
          data: (people) => [
            for (final person in people) personTile(person.id, person.name),
          ],
        ),
      ],
    );
  }
}

String _messageFor(Object error) => error is AppException
    ? error.message
    : 'Something went wrong. Please try again.';
