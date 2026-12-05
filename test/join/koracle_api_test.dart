import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koracle/src/join/koracle_api.dart';

const _grant = {
  'url': 'wss://example.livekit.cloud',
  'token': 'header.payload.signature',
  'room': 'DBDD-1C9C',
  'identity': '6f1c0e9a-0000-4000-8000-000000000000',
  'name': 'Ana',
  'expiresAt': '2026-12-05T22:00:00.000Z',
};

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

KoracleApi _api(
  MockClientHandler handler, {
  String base = 'https://api.example.dev',
  Duration timeout = const Duration(seconds: 10),
}) => KoracleApi(
  baseUrl: Uri.parse(base),
  client: MockClient(handler),
  timeout: timeout,
);

Matcher _fails(KoracleApiFailure failure) => throwsA(
  isA<KoracleApiException>().having((e) => e.failure, 'failure', failure),
);

void main() {
  group('createRoom', () {
    test('posts to /rooms and reads the code and link', () async {
      late http.Request sent;
      final api = _api((request) async {
        sent = request;
        return _json({
          'code': 'DBDD-1C9C',
          'link': 'https://api.example.dev/j/DBDD-1C9C',
        }, 201);
      });

      final invite = await api.createRoom();

      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://api.example.dev/rooms');
      expect(invite.code, 'DBDD-1C9C');
      expect(invite.link, 'https://api.example.dev/j/DBDD-1C9C');
    });

    test('fails on a body without a code', () async {
      final api = _api((_) async => _json({'link': 'x'}, 201));
      await expectLater(api.createRoom(), _fails(KoracleApiFailure.unexpected));
    });
  });

  group('join', () {
    test('posts the code and name as JSON and reads the grant', () async {
      late http.Request sent;
      final api = _api((request) async {
        sent = request;
        return _json(_grant, 200);
      });

      final grant = await api.join(code: 'DBDD-1C9C', name: 'Ana');

      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://api.example.dev/join');
      expect(sent.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(sent.body), {'code': 'DBDD-1C9C', 'name': 'Ana'});
      expect(grant.url, 'wss://example.livekit.cloud');
      expect(grant.token, 'header.payload.signature');
      expect(grant.room, 'DBDD-1C9C');
      expect(grant.name, 'Ana');
    });

    test('keeps a path in the base URL', () async {
      late Uri sent;
      final api = _api((request) async {
        sent = request.url;
        return _json(_grant, 200);
      }, base: 'https://example.dev/api');

      await api.join(code: 'DBDD-1C9C', name: 'Ana');

      expect(sent.toString(), 'https://example.dev/api/join');
    });

    test('fails on a body without a token', () async {
      final api = _api((_) async => _json({..._grant}..remove('token'), 200));
      await expectLater(
        api.join(code: 'DBDD-1C9C', name: 'Ana'),
        _fails(KoracleApiFailure.unexpected),
      );
    });

    final errors = {
      ('invalid_code', 400): KoracleApiFailure.invalidCode,
      ('invalid_name', 400): KoracleApiFailure.invalidName,
      ('rate_limited', 429): KoracleApiFailure.rateLimited,
      ('misconfigured', 500): KoracleApiFailure.misconfigured,
      ('invalid_json', 400): KoracleApiFailure.unexpected,
      ('payload_too_large', 413): KoracleApiFailure.unexpected,
    };
    for (final MapEntry(key: (code, status), value: failure)
        in errors.entries) {
      test('reads $code as ${failure.name}', () async {
        final api = _api((_) async => _json({'error': code}, status));
        await expectLater(
          api.join(code: 'DBDD-1C9C', name: 'Ana'),
          _fails(failure),
        );
      });
    }
  });

  group('without an answer from the API', () {
    test('a gateway error page reads as unreachable', () async {
      final api = _api((_) async => http.Response('<html>Bad gateway', 502));
      await expectLater(
        api.createRoom(),
        _fails(KoracleApiFailure.unreachable),
      );
    });

    test('a 429 without our body reads as rate limited', () async {
      final api = _api((_) async => http.Response('slow down', 429));
      await expectLater(
        api.createRoom(),
        _fails(KoracleApiFailure.rateLimited),
      );
    });

    test('a network error reads as unreachable', () async {
      final api = _api((_) async => throw http.ClientException('refused'));
      await expectLater(
        api.createRoom(),
        _fails(KoracleApiFailure.unreachable),
      );
    });

    test('a request past the timeout reads as unreachable', () async {
      final never = Completer<http.Response>();
      final api = _api(
        (_) => never.future,
        timeout: const Duration(milliseconds: 10),
      );
      await expectLater(
        api.createRoom(),
        _fails(KoracleApiFailure.unreachable),
      );
    });
  });

  test('builds the invite link the API serves', () {
    final api = _api((_) async => http.Response('', 404));
    expect(api.inviteLink('DBDD-1C9C'), 'https://api.example.dev/j/DBDD-1C9C');
  });
}
