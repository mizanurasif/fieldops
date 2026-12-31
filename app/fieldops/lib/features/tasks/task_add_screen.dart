import 'dart:typed_data';

import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/coming_soon_box.dart';
import 'package:fieldops/features/attachments/widgets/photo_picker_field.dart';
import 'package:fieldops/features/auth/domain/user.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/task_edit_controller.dart';
import 'package:fieldops/features/tasks/presentation/tasks_creation_provider.dart';
import 'package:fieldops/features/team/presentation/active_employees_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The form a manager fills in to create a task and assign it to someone, or
/// to edit [task] when there is one.
class TaskAddScreen extends ConsumerStatefulWidget {
  const TaskAddScreen({this.task, super.key});

  /// The task to edit. Null means "create a new one".
  final Task? task;

  @override
  ConsumerState<TaskAddScreen> createState() => _TaskAddScreenState();
}

class _TaskAddScreenState extends ConsumerState<TaskAddScreen> {
  // Identifies the Form, so _submit can run every field's validator.
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  /// Only shows [_dueAt] as text. The pickers fill it in, not the keyboard.
  final _dueController = TextEditingController();

  Priority _priority = Priority.medium; // Same default as the API.
  DateTime? _dueAt;
  String? _assigneeId;
  List<Uint8List> _photos = [];

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    if (task == null) return;
    // Editing: start with the task's current values.
    _titleController.text = task.title;
    _descriptionController.text = task.description ?? '';
    _locationController.text = task.locationName ?? '';
    _priority = task.priority;
    _dueAt = task.dueAt;
    _assigneeId = task.assigneeId;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Not in initState: formatting a date needs the app's language, which
    // can't be read from the context there yet.
    if (_dueController.text.isEmpty) _showDeadline();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _dueController.dispose();
    super.dispose();
  }

  /// Asks for the date, then the time. Closing either one changes nothing.
  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final current = _dueAt;
    var initialDate = DateTime(now.year + 1);
    var lastDate = DateTime(now.year + 2);
    if (current != null) {
      // Opens on the chosen date, or on today if that has passed. The picker
      // crashes when initialDate is outside firstDate..lastDate.
      initialDate = current.isBefore(now) ? now : current;
      if (current.isAfter(lastDate)) lastDate = current;
    }
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: lastDate,
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt ?? now),
    );
    if (time == null || !mounted) return;

    _dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    _showDeadline();
  }

  /// Writes [_dueAt] into the Deadline field.
  void _showDeadline() {
    final dueAt = _dueAt;
    if (dueAt == null) return;
    final loc = MaterialLocalizations.of(context);
    _dueController.text =
        '${loc.formatMediumDate(dueAt)} · '
        '${loc.formatTimeOfDay(TimeOfDay.fromDateTime(dueAt))}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // Closes the keyboard.

    final task = widget.task;
    if (task == null) {
      await _create();
    } else {
      await _saveChanges(task);
    }
  }

  Future<void> _saveChanges(Task task) async {
    final updated = await ref
        .read(taskEditControllerProvider.notifier)
        .save(
          taskId: task.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priority: _priority,
          locationName: _locationController.text.trim(),
          // Sent only when changed: a new deadline restarts its reminders,
          // and the API rejects an assignee who is no longer active.
          dueAt: _dueAt == task.dueAt ? null : _dueAt,
          assigneeId: _assigneeId == task.assigneeId ? null : _assigneeId,
        );
    // On failure the form stays open and shows the error.
    if (updated == null || !mounted) return;
    context.pop(updated); // Hands the new version to the details page.
  }

  Future<void> _create() async {
    final failedPhotos = await ref
        .read(taskCreationControllerProvider.notifier)
        .submitTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priority: _priority,
          locationName: _locationController.text.trim(),
          // The validators above made sure these two are filled in.
          dueAt: _dueAt!,
          assigneeId: _assigneeId!,
          photos: _photos,
        );
    // On failure the form stays open and shows the error.
    if (failedPhotos == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failedPhotos == 0
              ? 'Task created'
              : 'Task created, but $failedPhotos of ${_photos.length} '
                    "photos couldn't be uploaded",
        ),
      ),
    );
    context.goNamed(RouteNames.managerTasks);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.task != null;
    // Watching also keeps the autoDispose provider alive during the request.
    final submitState = isEditing
        ? ref.watch(taskEditControllerProvider)
        : ref.watch(taskCreationControllerProvider);
    final isSending = submitState.isLoading;

    // Can't go back while the request is running.
    return PopScope(
      canPop: !isSending,
      child: Scaffold(
        appBar: AppBar(title: Text(isEditing ? 'Edit task' : 'New task')),
        body: Form(
          key: _formKey,
          // Not a ListView: that drops fields scrolled off screen, and the
          // Form can't validate a field that isn't there.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _buildFields(isSending),
            ),
          ),
        ),
        bottomNavigationBar: _SubmitBar(
          label: isEditing ? 'Save changes' : 'Create task',
          sendingLabel: isEditing ? 'Saving…' : 'Creating…',
          isSending: isSending,
          error: submitState.error,
          onSubmit: _submit,
        ),
      ),
    );
  }

  List<Widget> _buildFields(bool isSending) {
    return [
      TextFormField(
        controller: _titleController,
        maxLength: 50, // Same limits as the API.
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        validator: (value) => (value ?? '').trim().length < 3
            ? 'Use at least 3 characters'
            : null,
        decoration: const InputDecoration(
          labelText: 'Title',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      TextFormField(
        controller: _descriptionController,
        minLines: 3,
        maxLines: 6,
        maxLength: 2000,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Description (optional)',
          alignLabelWithHint: true,
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      Text('Priority', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      SegmentedButton<Priority>(
        showSelectedIcon: false, // Leaves room for all four labels.
        segments: [
          for (final priority in Priority.values)
            ButtonSegment(value: priority, label: Text(priority.label)),
        ],
        // A Set because the widget can also allow several choices at once.
        selected: {_priority},
        onSelectionChanged: (selected) =>
            setState(() => _priority = selected.first),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _dueController,
        readOnly: true, // No keyboard: tapping opens the pickers.
        onTap: _pickDeadline,
        validator: (_) {
          final dueAt = _dueAt;
          if (dueAt == null) return 'Choose a deadline';
          // An overdue task may keep its old deadline.
          if (dueAt == widget.task?.dueAt) return null;
          if (dueAt.isBefore(DateTime.now())) return 'Choose a later time';
          return null;
        },
        decoration: const InputDecoration(
          labelText: 'Deadline',
          suffixIcon: Icon(Icons.calendar_today_outlined),
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 16),
      _AssigneePicker(
        task: widget.task,
        selectedId: _assigneeId,
        onChanged: (id) => setState(() => _assigneeId = id),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _locationController,
        maxLength: 200,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Location (optional)',
          hintText: 'e.g. Pump station 3',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      // TODO(tasks): pick the task's position with flutter_map.
      const ComingSoonBox(
        icon: Icons.map_outlined,
        text: 'Map · coming soon',
        height: 140,
      ),
      // Only for new tasks, for now.
      if (widget.task == null) ...[
        const SizedBox(height: 12),
        PhotoPickerField(
          photos: _photos,
          enabled: !isSending,
          onChanged: (photos) => setState(() => _photos = photos),
        ),
      ],
    ];
  }
}

/// "Assign to": a menu of the active employees.
class _AssigneePicker extends ConsumerWidget {
  const _AssigneePicker({
    required this.task,
    required this.selectedId,
    required this.onChanged,
  });

  /// The task being edited, or null for a new one.
  final Task? task;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employees = ref.watch(activeEmployeesProvider);
    final people = employees.value ?? const <User>[];
    final task = this.task;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Assign to',
            helperText: employees.isLoading ? 'Loading employees…' : null,
            border: const OutlineInputBorder(),
          ),
          items: [
            // The current assignee is always in the menu, even while the list
            // loads or if they are no longer active. Without a matching item
            // the dropdown would crash.
            if (task != null && !people.any((p) => p.id == task.assigneeId))
              DropdownMenuItem(
                value: task.assigneeId,
                child: Text(task.assigneeName),
              ),
            for (final person in people)
              DropdownMenuItem(value: person.id, child: Text(person.name)),
          ],
          onChanged: onChanged,
          validator: (id) => id == null ? 'Choose an employee' : null,
        ),
        if (employees.hasError && !employees.isLoading)
          Row(
            children: [
              const Expanded(child: Text("Couldn't load the employees")),
              TextButton(
                onPressed: () => ref.invalidate(activeEmployeesProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
      ],
    );
  }
}

/// The button fixed to the bottom, with the server's error above it.
class _SubmitBar extends StatelessWidget {
  const _SubmitBar({
    required this.label,
    required this.sendingLabel,
    required this.isSending,
    required this.error,
    required this.onSubmit,
  });

  final String label;

  /// The button's text while the request runs.
  final String sendingLabel;

  final bool isSending;
  final Object? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final error = this.error;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null && !isSending)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  error is AppException
                      ? error.message
                      : 'Something went wrong. Please try again.',
                  style: TextStyle(color: colors.error),
                ),
              ),
            SizedBox(
              height: 52,
              child: FilledButton(
                // A null onPressed disables the button.
                onPressed: isSending ? null : onSubmit,
                child: Text(
                  isSending ? sendingLabel : label,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
