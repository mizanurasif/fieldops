import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/issue_chips.dart';
import 'package:fieldops/features/attachments/presentation/attachment_providers.dart';
import 'package:fieldops/features/attachments/widgets/photo_gallery.dart';
import 'package:fieldops/features/auth/auth_controller.dart';
import 'package:fieldops/features/issues/assign_issue_sheet.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_status.dart';
import 'package:fieldops/features/issues/presentation/issue_details_provider.dart';
import 'package:fieldops/features/issues/presentation/issue_update_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One issue and what can be done with it. An issue moves through three
/// states: Open (just reported) → Acknowledged (a manager has seen it and can
/// assign someone) → Resolved.
///
/// Managers get both buttons, the assignee only Resolve, and everyone else
/// just reads. Managers and the reporter can also edit the issue's details.
class IssueDetailsScreen extends ConsumerWidget {
  const IssueDetailsScreen({required this.issueId, super.key});

  final String issueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(issueDetailsProvider(issueId));
    final user = ref.watch(authControllerProvider).value;
    final update = ref.watch(issueUpdateControllerProvider);
    final issue = details.value;

    final isManager = user?.isManager ?? false;
    final isAssignee =
        issue?.assigneeId != null && issue?.assigneeId == user?.id;
    final isReporter = issue != null && issue.reportedById == user?.id;
    // Busy until the change is saved and the new data has arrived.
    final isBusy = update.isLoading || details.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Issue'),
        actions: [
          if (issue != null && (isManager || isReporter))
            IconButton(
              onPressed: isBusy
                  ? null
                  : () => context.pushNamed(
                      isManager
                          ? RouteNames.managerEditIssue
                          : RouteNames.employeeEditIssue,
                      pathParameters: {'id': issue.id},
                      extra: issue,
                    ),
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit issue',
            ),
        ],
      ),
      body: details.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_messageFor(error), textAlign: TextAlign.center),
              TextButton(
                onPressed: () => ref.invalidate(issueDetailsProvider(issueId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (issue) => RefreshIndicator(
          onRefresh: () => ref.refresh(issueDetailsProvider(issueId).future),
          child: _IssueBody(
            issue: issue,
            // Assigning comes after acknowledging, and ends with resolving.
            onAssign:
                isManager && issue.status == IssueStatus.acknowledged && !isBusy
                ? () => showAssignIssueSheet(context, issue)
                : null,
          ),
        ),
      ),
      bottomNavigationBar: issue != null && (isManager || isAssignee)
          ? _ActionBar(
              issue: issue,
              isManager: isManager,
              isBusy: isBusy,
              error: update.error,
            )
          : null,
    );
  }
}

String _messageFor(Object error) => error is AppException
    ? error.message
    : 'Something went wrong. Please try again.';

class _IssueBody extends ConsumerWidget {
  const _IssueBody({required this.issue, required this.onAssign});

  final Issue issue;

  /// Opens the assign sheet. Null hides the button.
  final VoidCallback? onAssign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final onAssign = this.onAssign;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        Text(
          issue.title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            IssueSeverityChip(severity: issue.severity),
            IssueStatusChip(status: issue.status),
          ],
        ),
        const SizedBox(height: 16),
        _StatusSteps(status: issue.status),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              _FactRow(
                icon: Icons.category_outlined,
                label: 'Category',
                value: issue.category.label,
              ),
              _FactRow(
                icon: Icons.person_outline,
                label: 'Reported by',
                value: issue.reportedByName ?? 'Unknown',
              ),
              _FactRow(
                icon: Icons.engineering_outlined,
                label: 'Assigned to',
                value: issue.assigneeName ?? 'Nobody yet',
                trailing: onAssign == null
                    ? null
                    : TextButton(
                        onPressed: onAssign,
                        child: Text(
                          issue.assigneeId == null ? 'Assign' : 'Change',
                        ),
                      ),
              ),
              _FactRow(
                icon: Icons.location_on_outlined,
                label: 'Location',
                value: issue.address ?? 'No location',
              ),
              if (issue.status == IssueStatus.resolved)
                _FactRow(
                  icon: Icons.check_circle_outline,
                  label: 'Resolved by',
                  value: _resolvedText(context),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Description',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Text(
          issue.description,
          style: TextStyle(height: 1.5, color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        const Text(
          'Photos',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        PhotoGallery(
          photos: ref.watch(issuePhotosProvider(issue.id)),
          onRetry: () => ref.invalidate(issuePhotosProvider(issue.id)),
        ),
      ],
    );
  }

  /// "Rahim Uddin · Dec 23, 2026".
  String _resolvedText(BuildContext context) {
    final date = issue.resolvedAt?.toLocal();
    return [
      issue.resolvedByName ?? 'Unknown',
      if (date != null)
        MaterialLocalizations.of(context).formatMediumDate(date),
    ].join(' · ');
  }
}

/// The three states in order, with a tick on each one the issue has reached.
class _StatusSteps extends StatelessWidget {
  const _StatusSteps({required this.status});

  final IssueStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final step in IssueStatus.values)
          Expanded(
            child: Column(
              children: [
                // index is the enum value's position: open 0, acknowledged 1,
                // resolved 2.
                Icon(
                  step.index <= status.index
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: step.index <= status.index
                      ? colors.primary
                      : colors.outline,
                ),
                const SizedBox(height: 4),
                Text(
                  step.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: step == status
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final grey = Theme.of(context).colorScheme.onSurfaceVariant;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: grey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12, color: grey)),
                  Text(value),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// The buttons fixed to the bottom, with the server's error above them.
/// A button is greyed out when the issue isn't in the right state for it.
class _ActionBar extends ConsumerWidget {
  const _ActionBar({
    required this.issue,
    required this.isManager,
    required this.isBusy,
    required this.error,
  });

  final Issue issue;
  final bool isManager;
  final bool isBusy;
  final Object? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final controller = ref.read(issueUpdateControllerProvider.notifier);
    final error = this.error;
    final canAcknowledge = !isBusy && issue.status == IssueStatus.open;
    final canResolve = !isBusy && issue.status == IssueStatus.acknowledged;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null && !isBusy)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _messageFor(error),
                style: TextStyle(color: colors.error),
              ),
            ),
          Row(
            children: [
              if (isManager) ...[
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: canAcknowledge
                          ? () => controller.acknowledge(issue.id)
                          : null,
                      child: const Text('Acknowledge'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: canResolve
                        ? () => controller.resolve(issue.id)
                        : null,
                    child: const Text('Resolve'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
