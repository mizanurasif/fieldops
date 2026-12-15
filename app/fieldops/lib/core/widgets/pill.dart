import 'package:material_ui/material_ui.dart';

/// A small rounded label on a tinted background, used by the task and issue
/// chips. Two sizes from the FieldOps UI design:
/// - normal: 12 px medium text (status, severity)
/// - [strong]: 11 px bold, letter-spaced text (priority, OVERDUE)
class Pill extends StatelessWidget {
  const Pill({
    required this.label,
    required this.background,
    required this.foreground,
    this.strong = false,
    this.radius = 12,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;
  final bool strong;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: strong ? 8 : 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: strong ? 11 : 12,
          fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
          letterSpacing: strong ? 0.4 : null,
          color: foreground,
        ),
      ),
    );
  }
}
