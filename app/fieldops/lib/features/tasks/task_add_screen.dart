import 'package:fieldops/core/network/app_exception.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/coming_soon_box.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/presentation/tasks_creation_provider.dart';
import 'package:fieldops/features/team/presentation/active_employees_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The form a manager fills in to create a task and assign it to someone.
class TaskAddScreen extends ConsumerStatefulWidget {
  const TaskAddScreen({super.key});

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
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year + 1),
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt ?? now),
    );
    if (time == null || !mounted) return;

    final loc = MaterialLocalizations.of(context);
    _dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    _dueController.text =
        '${loc.formatMediumDate(date)} · ${loc.formatTimeOfDay(time)}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // Closes the keyboard.

    final saved = await ref
        .read(taskCreationControllerProvider.notifier)
        .submitTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priority: _priority,
          locationName: _locationController.text.trim(),
          // The validators above made sure these two are filled in.
          dueAt: _dueAt!,
          assigneeId: _assigneeId!,
        );
    // On failure the form stays open and shows the error.
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Task created')));
    context.goNamed(RouteNames.managerTasks);
  }

  @override
  Widget build(BuildContext context) {
    // Watching also keeps the autoDispose provider alive during the request.
    final submitState = ref.watch(taskCreationControllerProvider);
    final isSending = submitState.isLoading;

    // Can't go back while the request is running.
    return PopScope(
      canPop: !isSending,
      child: Scaffold(
        appBar: AppBar(title: const Text('New task')),
        body: Form(
          key: _formKey,
          // Not a ListView: that drops fields scrolled off screen, and the
          // Form can't validate a field that isn't there.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _buildFields(),
            ),
          ),
        ),
        bottomNavigationBar: _SubmitBar(
          isSending: isSending,
          error: submitState.error,
          onSubmit: _submit,
        ),
      ),
    );
  }

  List<Widget> _buildFields() {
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
      const SizedBox(height: 12),
      // TODO(tasks): pick photos with image_picker.
      const ComingSoonBox(
        icon: Icons.add_a_photo_outlined,
        text: 'Photos · coming soon',
        height: 72,
      ),
    ];
  }
}

/// "Assign to": a menu of the active employees.
class _AssigneePicker extends ConsumerWidget {
  const _AssigneePicker({required this.selectedId, required this.onChanged});

  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employees = ref.watch(activeEmployeesProvider);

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
            for (final person in employees.value ?? const [])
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
    required this.isSending,
    required this.error,
    required this.onSubmit,
  });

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
                  isSending ? 'Creating…' : 'Create task',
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
