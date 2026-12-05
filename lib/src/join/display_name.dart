/// Longest display name, in Unicode code points, as the KOracle API takes.
const displayNameMaxLength = 32;

final _whitespace = RegExp(r'\s+');

/// The name to send to the API: trimmed, with inner whitespace collapsed to
/// one space. Returns null when it is empty or longer than
/// [displayNameMaxLength].
///
/// The server also refuses invisible and bidi characters and stacked marks
/// (KOracleServer `src/name.ts`); the app only catches what someone is likely
/// to type, and shows the server's answer for the rest.
String? normalizeDisplayName(String input) {
  final name = input.trim().replaceAll(_whitespace, ' ');
  if (name.isEmpty || name.runes.length > displayNameMaxLength) return null;
  return name;
}
