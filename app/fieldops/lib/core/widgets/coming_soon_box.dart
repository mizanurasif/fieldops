import 'package:material_ui/material_ui.dart';

/// Grey box standing in for a feature that isn't built yet.
class ComingSoonBox extends StatelessWidget {
  const ComingSoonBox({
    required this.icon,
    required this.text,
    required this.height,
    super.key,
  });

  final IconData icon;
  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: colors.onSurfaceVariant),
          const SizedBox(height: 4),
          Text(
            text,
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
