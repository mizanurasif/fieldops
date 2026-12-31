import 'dart:typed_data';

import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/widgets/coming_soon_box.dart';
import 'package:fieldops/features/attachments/widgets/photo_picker_field.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/presentation/task_status_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Slides the "Update status" dialog up from the bottom. Gives back the
/// updated task after a save, or null if the user closed it.
Future<TaskUpdateResult?> showTaskUpdateDialog(
  BuildContext context,
  Task task,
) {
  return showGeneralDialog<TaskUpdateResult>(
    context: context,
    barrierDismissible: true, // Tap outside to close
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54, // Background dim color
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) =>
        _TaskUpdateDialog(task: task),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      // Offset(0, 1) starts off-screen at the bottom; Offset.zero is the
      // final center position.
      final tween = Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic));

      return SlideTransition(position: animation.drive(tween), child: child);
    },
  );
}

class _TaskUpdateDialog extends ConsumerStatefulWidget {
  const _TaskUpdateDialog({required this.task});
  final Task task;

  @override
  ConsumerState<_TaskUpdateDialog> createState() => _TaskUpdateDialogState();
}

class _TaskUpdateDialogState extends ConsumerState<_TaskUpdateDialog> {
  /// Employees can't cancel a task, so Cancelled is not offered.
  static const _options = [
    TaskStatus.pending,
    TaskStatus.inProgress,
    TaskStatus.completed,
  ];

  final _noteController = TextEditingController();
  late TaskStatus _selected = widget.task.status;
  List<Uint8List> _photos = [];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final result = await ref
        .read(taskStatusControllerProvider.notifier)
        .save(
          taskId: widget.task.id,
          status: _selected,
          note: _noteController.text.trim(),
          photos: _photos,
        );
    // On failure the dialog stays open and shows the error.
    if (result != null && mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final saveState = ref.watch(taskStatusControllerProvider);
    final isSaving = saveState.isLoading;
    final error = saveState.error;
    // The status can stay the same, but then there must be a note to add.
    final canSave =
        _selected != widget.task.status ||
        _noteController.text.trim().isNotEmpty;

    // Can't be closed while the request is running.
    return PopScope(
      canPop: !isSaving,
      child: AlertDialog(
        scrollable: true, // Keeps everything reachable above the keyboard.
        insetPadding: const EdgeInsets.all(16),
        title: const Text('Update status'),
        content: SizedBox(
          width: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RadioGroup<TaskStatus>(
                groupValue: _selected,
                onChanged: (status) {
                  if (status != null) setState(() => _selected = status);
                },
                child: Column(
                  children: [
                    for (final status in _options)
                      RadioListTile<TaskStatus>(
                        value: status,
                        enabled: !isSaving,
                        contentPadding: EdgeInsets.zero,
                        title: Text(status.label),
                        subtitle: status == widget.task.status
                            ? const Text('Current status')
                            : null,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                enabled: !isSaving,
                onChanged: (_) => setState(() {}), // Re-checks canSave.
                minLines: 2,
                maxLines: 4,
                maxLength: 1000, // Same limit as the API.
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Note',
                  helperText: 'Optional when you change the status',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              PhotoPickerField(
                photos: _photos,
                enabled: !isSaving,
                onChanged: (photos) => setState(() => _photos = photos),
              ),
              const SizedBox(height: 12),
              // TODO(tasks): show the GPS position with flutter_map.
              const ComingSoonBox(
                icon: Icons.map_outlined,
                text: 'Map · coming soon',
                height: 110,
              ),
              if (error != null && !isSaving) ...[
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
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: canSave && !isSaving ? _save : null,
            child: isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
