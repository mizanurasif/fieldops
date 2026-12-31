import 'dart:typed_data';

import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/coming_soon_box.dart';
import 'package:fieldops/features/attachments/widgets/photo_picker_field.dart';
import 'package:fieldops/features/issues/domain/issue.dart';
import 'package:fieldops/features/issues/domain/issue_category.dart';
import 'package:fieldops/features/issues/domain/issue_severity.dart';
import 'package:fieldops/features/issues/presentation/issue_edit_controller.dart';
import 'package:fieldops/features/issues/presentation/report_issue_controller.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/presentation/open_tasks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The form an employee fills in to report a problem from the field, or to
/// edit [issue] when there is one (managers can edit too).
class ReportIssueScreen extends ConsumerStatefulWidget {
  const ReportIssueScreen({this.issue, super.key});

  /// The issue to edit. Null means "report a new one".
  final Issue? issue;

  @override
  ConsumerState<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends ConsumerState<ReportIssueScreen> {
  // Identifies the Form, so _submit can run every field's validator.
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  IssueCategory? _category;
  IssueSeverity? _severity;
  Task? _task;
  List<Uint8List> _photos = [];

  @override
  void initState() {
    super.initState();
    final issue = widget.issue;
    if (issue == null) return;
    // Editing: start with the issue's current values.
    _titleController.text = issue.title;
    _descriptionController.text = issue.description;
    _category = issue.category;
    _severity = issue.severity;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // Closes the keyboard.

    final issue = widget.issue;
    if (issue == null) {
      await _report();
    } else {
      await _saveChanges(issue);
    }
  }

  Future<void> _saveChanges(Issue issue) async {
    final saved = await ref
        .read(issueEditControllerProvider.notifier)
        .save(
          issueId: issue.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _category!, // The validators made sure these are chosen.
          severity: _severity!,
        );
    // On failure the form stays open and shows the error.
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Issue updated')));
    context.pop(); // The details page reloads the issue by itself.
  }

  Future<void> _report() async {
    final failedPhotos = await ref
        .read(reportIssueControllerProvider.notifier)
        .submit(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _category!, // The validators made sure these are chosen.
          severity: _severity!,
          taskId: _task?.id,
          photos: _photos,
        );
    // On failure the form stays open and shows the error.
    if (failedPhotos == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failedPhotos == 0
              ? 'Issue reported'
              : 'Issue reported, but $failedPhotos of ${_photos.length} '
                    "photos couldn't be uploaded",
        ),
      ),
    );
    context.goNamed(RouteNames.employeeIssues);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.issue != null;
    final submitState = isEditing
        ? ref.watch(issueEditControllerProvider)
        : ref.watch(reportIssueControllerProvider);
    final isSending = submitState.isLoading;

    // Can't go back while the request is running.
    return PopScope(
      canPop: !isSending,
      child: Scaffold(
        appBar: AppBar(title: Text(isEditing ? 'Edit issue' : 'Report issue')),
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
          label: isEditing ? 'Save changes' : 'Submit issue',
          sendingLabel: isEditing ? 'Saving…' : 'Sending…',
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
        enabled: !isSending,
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
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DropdownButtonFormField<IssueCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final category in IssueCategory.values)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category.label),
                  ),
              ],
              // A null onChanged disables the menu.
              onChanged: isSending ? null : (value) => _category = value,
              validator: (value) => value == null ? 'Choose one' : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<IssueSeverity>(
              initialValue: _severity,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Severity',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final severity in IssueSeverity.values)
                  DropdownMenuItem(
                    value: severity,
                    child: Text(severity.label),
                  ),
              ],
              onChanged: isSending ? null : (value) => _severity = value,
              validator: (value) => value == null ? 'Choose one' : null,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _descriptionController,
        enabled: !isSending,
        minLines: 3,
        maxLines: 6,
        maxLength: 2000,
        textCapitalization: TextCapitalization.sentences,
        validator: (value) => (value ?? '').trim().length < 10
            ? 'Use at least 10 characters'
            : null,
        decoration: const InputDecoration(
          labelText: 'Description',
          helperText: 'At least 10 characters',
          alignLabelWithHint: true,
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      // Only for new issues, for now.
      if (widget.issue == null) ...[
        PhotoPickerField(
          photos: _photos,
          enabled: !isSending,
          onChanged: (photos) => setState(() => _photos = photos),
        ),
        const SizedBox(height: 12),
      ],
      // TODO(issues): fill in GPS and address with geolocator and geocoding.
      const ComingSoonBox(
        icon: Icons.location_on_outlined,
        text: 'Location · coming soon',
        height: 72,
      ),
      // Only for new issues. Editing keeps the link as it is: the API accepts
      // only the reporter's own tasks, and a manager's list has everyone's.
      if (widget.issue == null) ...[
        const SizedBox(height: 16),
        _TaskPicker(
          selected: _task,
          enabled: !isSending,
          onChanged: (task) => setState(() => _task = task),
        ),
      ],
    ];
  }
}

/// "Link to a task": None, or one of the employee's pending or in-progress
/// tasks. The link is optional, so a failed load doesn't block the form.
class _TaskPicker extends ConsumerWidget {
  const _TaskPicker({
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final Task? selected;
  final bool enabled;
  final ValueChanged<Task?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final openTasks = ref.watch(openTasksProvider);
    final tasks = openTasks.value ?? const <Task>[];
    final selected = this.selected;
    // Compared by id, because a reload creates new Task objects. The chosen
    // task stays in the menu even if a reload no longer includes it.
    final options = [
      ...tasks,
      if (selected != null && !tasks.any((t) => t.id == selected.id)) selected,
    ];

    final String? helperText;
    if (openTasks.isLoading) {
      helperText = 'Loading your tasks…';
    } else if (!openTasks.hasError && tasks.isEmpty) {
      helperText = 'You have no pending or in-progress tasks';
    } else {
      helperText = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputDecorator(
          decoration: InputDecoration(
            labelText: 'Link to a task (optional)',
            helperText: helperText,
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: selected?.id,
              isExpanded: true,
              items: [
                const DropdownMenuItem(child: Text('None')),
                for (final task in options)
                  DropdownMenuItem(
                    value: task.id,
                    child: Text(
                      '${task.title} · ${task.status.label}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: enabled
                  ? (id) => onChanged(
                      id == null ? null : options.firstWhere((t) => t.id == id),
                    )
                  : null,
            ),
          ),
        ),
        if (openTasks.hasError && !openTasks.isLoading)
          Row(
            children: [
              const Expanded(child: Text("Couldn't load your tasks")),
              TextButton(
                onPressed: () => ref.invalidate(openTasksProvider),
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
              onPressed: isSending ? null : onSubmit,
              child: Text(
                isSending ? sendingLabel : label,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
