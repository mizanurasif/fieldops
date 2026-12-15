import 'package:material_ui/material_ui.dart';

/// A dashboard tile: an icon, a big number and a label underneath.
/// Border, corner radius and background come from the theme's cardTheme.
class StatCard extends StatelessWidget {
  const new({
    required this.value,
    required this.label,
    required this.icon,
    this.color,
    this.onTap,
    super.key,
  });

  final int value;
  final String label;
  final IconData icon;

  /// Colour for the icon and number. Defaults to the theme's primary colour.
  final Color? color;

  /// Optional tap action, e.g. open the task list filtered by this status.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;

    return Card(
      // Clip so the InkWell ripple stays inside the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent),
              const SizedBox(height: 8),
              Text(
                '$value',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
