import 'package:material_ui/material_ui.dart';
import 'package:kodev_ui/kodev_ui.dart';

/// The app's theme: the Design System's [KODevTheme.dark], with its IBM Plex
/// Mono, buttons and snack bar, plus the fields, checkboxes and dialogs that
/// kodev_ui doesn't theme yet.
ThemeData koracleTheme() {
  const colors = KODevColors.dark;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: color),
  );

  return KODevTheme.dark.copyWith(
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.bgRaised,
      hintStyle: TextStyle(color: colors.inkMuted),
      border: border(colors.border),
      enabledBorder: border(colors.border),
      focusedBorder: border(colors.focusRing),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const RoundedRectangleBorder(),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.accent
            : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(colors.onAccent),
      side: BorderSide(color: colors.borderStrong),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.bg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(side: BorderSide(color: colors.border)),
    ),
  );
}
