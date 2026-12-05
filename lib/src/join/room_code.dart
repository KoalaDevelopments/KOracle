/// Room codes as the KOracle API hands them out: 8 symbols of Crockford
/// base32 (40 bits), shown as `XXXX-XXXX`.
///
/// This mirrors `normalizeCode` in KOracleServer `src/code.ts`, so the app
/// can reject a mistyped code before asking the server. The server stays the
/// authority: it reads every code again.
library;

/// Digits and capital letters without I, L, O and U.
const roomCodeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// Symbols in a room code.
const roomCodeLength = 8;

/// Longest input [normalizeRoomCode] reads before giving up, like the server.
const _maxInputLength = 32;

/// Spaces and hyphens, including the dashes keyboards and chat apps put in
/// place of a hyphen.
final _separators = RegExp(r'[\s\-‐-―−]');

final _asciiAlphanumeric = RegExp(r'^[0-9A-Za-z]*$');

/// Reads a room code the way Crockford base32 decodes: case, spaces and
/// hyphens don't matter, I and L read as 1 and O reads as 0. Returns the code
/// as `XXXX-XXXX`, or null when [input] is not a room code.
String? normalizeRoomCode(String input) {
  if (input.length > _maxInputLength) return null;
  final compact = input.replaceAll(_separators, '');
  if (compact.length != roomCodeLength ||
      !_asciiAlphanumeric.hasMatch(compact)) {
    return null;
  }
  final symbols = compact
      .toUpperCase()
      .replaceAll(RegExp('[IL]'), '1')
      .replaceAll('O', '0');
  for (final symbol in symbols.split('')) {
    if (!roomCodeAlphabet.contains(symbol)) return null;
  }
  return '${symbols.substring(0, 4)}-${symbols.substring(4)}';
}

/// The room code in a link that opens a room: the deep link
/// `koracle://join/XXXX-XXXX` or the invite page `https://<api>/j/XXXX-XXXX`.
/// Returns null for any other link.
String? roomCodeFromLink(Uri link) {
  final segments = link.pathSegments.where((s) => s.isNotEmpty).toList();
  if (link.scheme == 'koracle') {
    // koracle://join/CODE parses with "join" as the host; koracle:join/CODE
    // and koracle:///join/CODE put it in the path.
    final parts = [if (link.host.isNotEmpty) link.host, ...segments];
    if (parts.length != 2 || parts.first.toLowerCase() != 'join') return null;
    return normalizeRoomCode(parts.last);
  }
  if (link.scheme == 'https' || link.scheme == 'http') {
    if (segments.length != 2 || segments.first != 'j') return null;
    return normalizeRoomCode(segments.last);
  }
  return null;
}

/// The room code in what someone typed or pasted: a code, or one of the
/// links [roomCodeFromLink] reads. Returns null when there is none.
String? roomCodeFromInput(String input) {
  final text = input.trim();
  if (text.contains('://')) {
    final link = Uri.tryParse(text);
    return link == null ? null : roomCodeFromLink(link);
  }
  return normalizeRoomCode(text);
}
