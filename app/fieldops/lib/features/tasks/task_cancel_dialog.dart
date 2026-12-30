import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/task_cancel_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks the manager to confirm, then cancels [task]. Gives back the cancelled
/// task, or null if they kept it.
Future<Task?> showTaskCancelDialog(BuildContext context, Task task) {
  return showDialog<Task>(
    context: context,
    builder: (_) => _TaskCancelDialog(task: task),
  );
}

class _TaskCancelDialog extends ConsumerWidget {
  const _TaskCancelDialog({required this.task});
  final Task task;

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final cancelled = await ref
        .read(taskCancelControllerProvider.notifier)
        .cancel(task.id);
    // On failure the dialog stays open and shows the error.
    if (cancelled != null && context.mounted) {
      Navigator.of(context).pop(cancelled);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final cancelState = ref.watch(taskCancelControllerProvider);
    final isCancelling = cancelState.isLoading;
    final error = cancelState.error;

    // Can't be closed while the request is running.
    return PopScope(
      canPop: !isCancelling,
      child: AlertDialog(
        scrollable: true, // For small screens and large text.
        title: const Text('Cancel this task?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${task.title}" will be marked as cancelled, and '
              "${task.assigneeName} can't work on it any more. "
              "This can't be undone.",
            ),
            if (error != null && !isCancelling) ...[
              const SizedBox(height: 12),
              Text(
                error is AppException
                    ? error.message
                    : 'Something went wrong. Please try again.',
                style: TextStyle(color: colors.error),
              ),
            ],
          ],
        ),
        actions: [
          // Not "Cancel": here that could mean either button.
          TextButton(
            onPressed: isCancelling ? null : () => Navigator.of(context).pop(),
            child: const Text('Keep task'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: isCancelling ? null : () => _confirm(context, ref),
            child: Text(isCancelling ? 'Cancelling…' : 'Yes, cancel it'),
          ),
        ],
      ),
    );
  }
}
