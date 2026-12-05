import 'package:flutter_test/flutter_test.dart';
import 'package:koracle/src/join/display_name.dart';

void main() {
  test('trims and collapses whitespace', () {
    expect(normalizeDisplayName('  Ana   Clara \n'), 'Ana Clara');
  });

  test('rejects an empty name', () {
    expect(normalizeDisplayName(''), isNull);
    expect(normalizeDisplayName(' \t\n'), isNull);
  });

  test('counts code points, not UTF-16 units', () {
    final emoji = '\u{1F428}' * displayNameMaxLength;
    expect(normalizeDisplayName(emoji), emoji);
    expect(normalizeDisplayName('${emoji}a'), isNull);
    expect(normalizeDisplayName('a' * (displayNameMaxLength + 1)), isNull);
  });
}
