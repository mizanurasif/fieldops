import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Holds whether the app follows the phone's setting, or is forced light/dark.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system; // starting value: follow the phone

  /// Switches to the opposite of what is on screen now. Pass the current
  /// brightness because `Them eMode.system` can be either light or dark.
  void toggle(bool isDarkNow) {
    state = isDarkNow ? ThemeMode.light : ThemeMode.dark;
  }

  void setMode(ThemeMode mode) => state = mode;
}

/// The provider widgets use: `ref.watch(themeModeControllerProvider)`.
//final themeModeControllerProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
final themeModeControllerProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(() {
      return ThemeModeController();
    });
