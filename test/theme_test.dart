import 'package:flutter_test/flutter_test.dart';
import 'package:kodev_ui/kodev_ui.dart';
import 'package:koracle/src/theme.dart';

void main() {
  test('builds on the Design System theme and its bundled font', () {
    final theme = koracleTheme();

    expect(theme.extension<KODevColors>(), KODevColors.dark);
    expect(
      theme.textTheme.bodyMedium?.fontFamily,
      'packages/${KODevType.package}/${KODevType.family}',
    );
    expect(theme.filledButtonTheme, KODevTheme.dark.filledButtonTheme);
    expect(theme.inputDecorationTheme.fillColor, KODevColors.dark.bgRaised);
    expect(theme.dialogTheme.backgroundColor, KODevColors.dark.bg);
  });
}
