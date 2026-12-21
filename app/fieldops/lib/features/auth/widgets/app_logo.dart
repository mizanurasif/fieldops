import 'package:material_ui/material_ui.dart';

/// Stand-in logo: an icon and the app name. Swap the icon for an
/// `Image.asset` once there is a real logo file.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Icon(
            Icons.engineering_outlined,
            size: 48,
            color: colors.onPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'FieldOps',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
