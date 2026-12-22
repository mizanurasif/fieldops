import 'package:fieldops/core/router/app_router.dart';
import 'package:fieldops/core/theme/theme.dart';
import 'package:fieldops/core/theme/theme_mode_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(
    // ProviderScope stores the state of every provider in the app.
    const ProviderScope(child: MyApp()),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'FieldOps',
      theme: lightMode,
      darkTheme: darkMode,
      // Rebuilds MaterialApp whenever the theme mode changes.
      themeMode: ref.watch(themeModeControllerProvider),
      // Picks the screen to show and sends each role to its own section.
      routerConfig: ref.watch(routerProvider),
    );
  }
}
