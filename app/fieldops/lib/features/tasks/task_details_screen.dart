import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/widgets/task_chips.dart';
import 'package:fieldops/features/tasks/domain/task.dart';
import 'package:fieldops/features/tasks/domain/task_activity.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:fieldops/features/tasks/presentation/task_activity_provider.dart';
import 'package:fieldops/features/tasks/task_cancel_dialog.dart';
import 'package:fieldops/features/tasks/task_update_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Dummy photos until the API sends attachments.
const _dummyPhotos = [
  'https://picsum.photos/id/1067/300/300',
  'https://picsum.photos/id/1076/300/300',
  'https://picsum.photos/id/1080/300/300',
];

class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({
    required this.taskId,
    required this.task,
    this.isManager = false,
    super.key,
  });

  final Task task;
  final String taskId;

  /// Managers can edit and cancel the task; employees can update its status.
  /// Only the manager's route turns this on.
  final bool isManager;

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  /// Starts as the task from the list; replaced after an edit, a status
  /// update or a cancel.
  late Task task = widget.task;

  Future<void> _edit() async {
    // The form sends the updated task back when it closes, or null if the
    // manager went back without saving.
    final updated = await context.pushNamed<Task>(
      RouteNames.managerEditTask,
      pathParameters: {'id': task.id},
      extra: task,
    );
    if (updated == null || !mounted) return;
    setState(() => task = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Task updated')));
  }

  Future<void> _updateStatus() async {
    final updated = await showTaskUpdateDialog(context, task);
    if (updated == null || !mounted) return;
    setState(() => task = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Status updated')));
  }

  Future<void> _cancel() async {
    final cancelled = await showTaskCancelDialog(context, task);
    if (cancelled == null || !mounted) return;
    setState(() => task = cancelled);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Task cancelled')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // A completed or cancelled task is finished: its status can't change, and
    // there is nothing left to cancel.
    final isActive =
        task.status == TaskStatus.pending ||
        task.status == TaskStatus.inProgress;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Task'),
        actions: [
          if (widget.isManager)
            IconButton(
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit task',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          Text(
            task.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          // Wrap = a Row that moves chips to the next line if they don't fit.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PriorityChip(priority: task.priority),
              StatusBadge(status: task.status),
              if (task.isOverdue) const OverdueBadge(),
            ],
          ),
          const SizedBox(height: 16),
          _FactsCard(task: task),
          if (task.description != null) ...[
            const SizedBox(height: 16),
            const _SectionTitle('Description'),
            Text(
              task.description!,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          const _SectionTitle('Photos'),
          const _PhotoRow(urls: _dummyPhotos),
          const SizedBox(height: 16),
          const _SectionTitle('Activity'),
          _ActivitySection(taskId: widget.taskId),
        ],
      ),
      // The bottom button stays fixed while the content scrolls.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: SizedBox(
            height: 52,
            child: widget.isManager
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                    ),
                    onPressed: isActive ? _cancel : null,
                    child: const Text(
                      'Cancel task',
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : FilledButton(
                    onPressed: isActive ? _updateStatus : null,
                    child: const Text(
                      'Update status',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// White card with Due, Assigned to and Location.
class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    final due =
        '${loc.formatMediumDate(task.dueAt)} · '
        '${loc.formatTimeOfDay(TimeOfDay.fromDateTime(task.dueAt))}';

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _FactRow(
            icon: Icons.schedule,
            label: 'Due',
            value: task.isOverdue ? '$due · overdue' : due,
            valueColor: task.isOverdue ? const Color(0xFFB71C1C) : null,
          ),
          _FactRow(
            icon: Icons.person_outline,
            label: 'Assigned to',
            value: task.assigneeName,
          ),
          _FactRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: task.locationName ?? 'No location',
            trailing: TextButton(
              onPressed: () {
                // Dummy for now. Later this opens the flutter_map screen.
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Map coming soon')),
                );
              },
              child: const Text('Open map'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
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
                  Text(
                    value,
                    style: TextStyle(fontSize: 14, color: valueColor),
                  ),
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

/// Square photo thumbnails loaded from the internet.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow({required this.urls});
  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            urls[i],
            width: 84,
            height: 84,
            fit: BoxFit.cover,
            // Shown if there's no internet or the link is broken.
            errorBuilder: (_, _, _) => Container(
              width: 84,
              height: 84,
              color: const Color(0xFFDCE6F2),
              child: const Icon(Icons.image_outlined),
            ),
          ),
        ),
      ),
    );
  }
}

/// Loads the task's history from the server and shows it as a timeline.
class _ActivitySection extends ConsumerWidget {
  const _ActivitySection({required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(taskActivityProvider(taskId));

    return activity.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Column(
        children: [
          Text(error.toString()),
          TextButton(
            onPressed: () => ref.invalidate(taskActivityProvider(taskId)),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (items) => items.isEmpty
          ? const Text('No activity yet')
          : Column(
              children: [
                for (var i = 0; i < items.length; i++)
                  _TimelineRow(
                    item: items[i],
                    isLatest: i == 0, // The server sends newest first.
                    isLast: i == items.length - 1,
                  ),
              ],
            ),
    );
  }
}

/// One timeline entry: a dot, a line down to the next dot, and three lines of
/// text: the status, the note (if there is one), then who and when.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.item,
    required this.isLatest,
    required this.isLast,
  });
  final TaskActivity item;
  final bool isLatest;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loc = MaterialLocalizations.of(context);
    final note = item.note;
    final time = loc.formatTimeOfDay(TimeOfDay.fromDateTime(item.createdAt));
    final meta =
        '${item.userName} · ${loc.formatMediumDate(item.createdAt)} · $time';

    // IntrinsicHeight lets the grey line stretch to the text's height.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 12,
            child: Column(
              children: [
                const SizedBox(height: 3),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isLatest
                        ? const Color(0xFF1976D2)
                        : const Color(0xFF9E9E9E),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : colors.outlineVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.toStatus.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (note != null && note.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(note, style: const TextStyle(fontSize: 14)),
                    ),
                  Text(
                    meta,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
