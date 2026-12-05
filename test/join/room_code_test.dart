import 'package:flutter_test/flutter_test.dart';
import 'package:koracle/src/join/room_code.dart';

void main() {
  group('normalizeRoomCode', () {
    test('formats a code as XXXX-XXXX', () {
      expect(normalizeRoomCode('DBDD1C9C'), 'DBDD-1C9C');
      expect(normalizeRoomCode('DBDD-1C9C'), 'DBDD-1C9C');
    });

    test('ignores case, spaces, hyphens and look-alike dashes', () {
      expect(normalizeRoomCode(' dbdd 1c9c '), 'DBDD-1C9C');
      expect(normalizeRoomCode('db-dd-1c-9c'), 'DBDD-1C9C');
      expect(normalizeRoomCode('DBDD–1C9C'), 'DBDD-1C9C');
      expect(normalizeRoomCode('DBDD−1C9C'), 'DBDD-1C9C');
    });

    test('reads I and L as 1 and O as 0', () {
      expect(normalizeRoomCode('IlLi-OoOo'), '1111-0000');
    });

    test('rejects a wrong length, U and symbols outside the alphabet', () {
      expect(normalizeRoomCode(''), isNull);
      expect(normalizeRoomCode('DBDD-1C9'), isNull);
      expect(normalizeRoomCode('DBDD-1C9CA'), isNull);
      expect(normalizeRoomCode('DBDD-1C9U'), isNull);
      expect(normalizeRoomCode('DBDD-1C9!'), isNull);
    });

    test('rejects letters outside ASCII that uppercase to Latin ones', () {
      expect(normalizeRoomCode('DBDD-1C9ß'), isNull);
      expect(normalizeRoomCode('DBDD-1C9ı'), isNull);
    });

    test('rejects input longer than the server reads', () {
      expect(normalizeRoomCode('DBDD${' ' * 30}1C9C'), isNull);
    });
  });

  group('roomCodeFromLink', () {
    test('reads the deep link', () {
      expect(
        roomCodeFromLink(Uri.parse('koracle://join/DBDD-1C9C')),
        'DBDD-1C9C',
      );
      expect(
        roomCodeFromLink(Uri.parse('koracle://join/dbdd1c9c/')),
        'DBDD-1C9C',
      );
      expect(
        roomCodeFromLink(Uri.parse('koracle:///join/DBDD-1C9C')),
        'DBDD-1C9C',
      );
    });

    test('reads the invite page', () {
      expect(
        roomCodeFromLink(Uri.parse('https://api.example.dev/j/DBDD-1C9C')),
        'DBDD-1C9C',
      );
    });

    test('rejects other links', () {
      expect(roomCodeFromLink(Uri.parse('koracle://open/DBDD-1C9C')), isNull);
      expect(roomCodeFromLink(Uri.parse('koracle://join')), isNull);
      expect(roomCodeFromLink(Uri.parse('koracle://join/DBDD-1C9U')), isNull);
      expect(
        roomCodeFromLink(Uri.parse('https://example.dev/x/DBDD-1C9C')),
        isNull,
      );
      expect(
        roomCodeFromLink(Uri.parse('ftp://example.dev/j/DBDD-1C9C')),
        isNull,
      );
    });
  });

  group('roomCodeFromInput', () {
    test('takes a code or a pasted link', () {
      expect(roomCodeFromInput('dbdd-1c9c'), 'DBDD-1C9C');
      expect(
        roomCodeFromInput(' https://api.example.dev/j/DBDD-1C9C\n'),
        'DBDD-1C9C',
      );
      expect(roomCodeFromInput('koracle://join/DBDD-1C9C'), 'DBDD-1C9C');
    });

    test('rejects anything else', () {
      expect(roomCodeFromInput('header.payload.signature'), isNull);
      expect(roomCodeFromInput('https://example.dev/'), isNull);
    });
  });
}
