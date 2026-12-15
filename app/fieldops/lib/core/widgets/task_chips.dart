import 'package:fieldops/core/widgets/pill.dart';
import 'package:fieldops/features/tasks/domain/priority.dart';
import 'package:fieldops/features/tasks/domain/task_status.dart';
import 'package:material_ui/material_ui.dart';

/// Priority colours from the FieldOps UI design: the strong [color] for the
/// task card's left edge, and the light [tint] + dark [onTint] for the chip.
extension PriorityColors on Priority {
  Color get color => switch (this) {
    Priority.urgent => const Color(0xFFD32F2F),
    Priority.high => const Color(0xFFF57C00),
    Priority.medium => const Color(0xFF1976D2),
    Priority.low => const Color(0xFF757575),
  };

  Color get tint => switch (this) {
    Priority.urgent => const Color(0xFFFDECEC),
    Priority.high => const Color(0xFFFFF1E0),
    Priority.medium => const Color(0xFFE3F0FD),
    Priority.low => const Color(0xFFEEEEEE),
  };

  Color get onTint => switch (this) {
    Priority.urgent => const Color(0xFFB71C1C),
    Priority.high => const Color(0xFFA84300),
    Priority.medium => const Color(0xFF0D47A1),
    Priority.low => const Color(0xFF424242),
  };
}

/// Small coloured chip with the priority name, e.g. "Urgent".
class PriorityChip extends StatelessWidget {
  const PriorityChip({required this.priority, super.key});

  final Priority priority;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: priority.label,
      background: priority.tint,
      foreground: priority.onTint,
      strong: true,
      radius: 8,
    );
  }
}

/// Task status pill, e.g. a light blue "In progress".
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.status, super.key});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      TaskStatus.pending => (const Color(0xFFFFF4D6), const Color(0xFF7A4F00)),
      TaskStatus.inProgress => (
        const Color(0xFFE3F0FD),
        const Color(0xFF0D47A1),
      ),
      TaskStatus.completed => (
        const Color(0xFFE5F4E6),
        const Color(0xFF1B5E20),
      ),
      // Not in the design; neutral grey like a Low priority.
      TaskStatus.cancelled => (
        const Color(0xFFEEEEEE),
        const Color(0xFF424242),
      ),
    };
    return Pill(
      label: status.label,
      background: background,
      foreground: foreground,
    );
  }
}

/// Red "OVERDUE" pill, shown when a task is past its due time and still
/// pending or in progress.
class OverdueBadge extends StatelessWidget {
  const OverdueBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return const Pill(
      label: 'OVERDUE',
      background: Color(0xFFC62828),
      foreground: Colors.white,
      strong: true,
    );
  }
}
