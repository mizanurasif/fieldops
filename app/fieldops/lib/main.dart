import 'package:fieldops/core/router/app_router.dart';
import 'package:fieldops/core/router/route_names.dart';
import 'package:fieldops/core/theme/theme.dart';
import 'package:fieldops/core/theme/theme_mode_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
      routerConfig: appRouter,
    );
  }
}

/// Temporary role picker, shown after login. It goes away once login returns a
/// user with a role and the router can redirect by it.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('FieldOps')),
      body: Column(
        children: [
          // goNamed (not pushNamed) replaces this screen, so the back button
          // can't return to the role picker.
          ElevatedButton(
            onPressed: () {
              context.goNamed(RouteNames.deshboardManager);
            },
            child: const Text("Manager"),
          ),
          ElevatedButton(
            onPressed: () {
              context.goNamed(RouteNames.deshboardEmployee);
            },
            child: const Text("Employee"),
          ),
        ],
      ),
    );
  }
}
