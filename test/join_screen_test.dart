import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koracle/src/join/join_memory.dart';
import 'package:koracle/src/join/koracle_api.dart';
import 'package:koracle/src/join_screen.dart';
import 'package:koracle/src/theme.dart';
import 'package:material_ui/material_ui.dart';

class _Memory implements JoinMemory {
  LastJoin last = const LastJoin();

  @override
  Future<LastJoin> load() async => last;

  @override
  Future<void> save({required String code, required String name}) async {
    last = LastJoin(code: code, name: name);
  }
}

/// A fake KOracle API: answers each path with [answers], and records
/// what was sent.
class _Server {
  _Server(this.answers);

  final Map<String, http.Response Function(Map<String, Object?>)> answers;
  final requests = <(String, Map<String, Object?>)>[];

  KoracleApi get api => KoracleApi(
    baseUrl: Uri.parse('https://api.example.dev'),
    client: MockClient((request) async {
      final path = request.url.path;
      final body = request.body.isEmpty
          ? <String, Object?>{}
          : jsonDecode(request.body) as Map<String, Object?>;
      requests.add((path, body));
      final answer = answers[path];
      return answer == null ? http.Response('', 404) : answer(body);
    }),
  );
}

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response _grant(Map<String, Object?> body) => _json({
  'url': 'wss://example.livekit.cloud',
  'token': 'header.payload.signature',
  'room': body['code'],
  'identity': 'id',
  'name': body['name'],
  'expiresAt': '2026-12-05T22:00:00.000Z',
}, 200);

final _name = find.byKey(const Key('join.name'));
final _code = find.byKey(const Key('join.code'));
final _error = find.byKey(const Key('join.error'));

void main() {
  late _Memory memory;
  late List<JoinGrant> connected;
  late ValueNotifier<String?> linkedCode;

  setUp(() {
    memory = _Memory();
    connected = [];
    linkedCode = ValueNotifier(null);
  });

  Future<void> pump(
    WidgetTester tester,
    _Server server, {
    ConnectToRoom? connect,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: koracleTheme(),
        home: JoinScreen(
          api: server.api,
          memory: memory,
          connect: connect ?? (grant) async => connected.add(grant),
          linkedCode: linkedCode,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(field).controller!.text;

  testWidgets('fills the last code and name', (tester) async {
    memory.last = const LastJoin(code: 'DBDD-1C9C', name: 'Ana');
    await pump(tester, _Server({}));

    expect(fieldText(tester, _name), 'Ana');
    expect(fieldText(tester, _code), 'DBDD-1C9C');
  });

  testWidgets('a code from a link wins over the last one', (tester) async {
    memory.last = const LastJoin(code: 'AAAA-AAAA', name: 'Ana');
    linkedCode.value = 'DBDD-1C9C';
    await pump(tester, _Server({}));

    expect(fieldText(tester, _code), 'DBDD-1C9C');
  });

  testWidgets('fills the code of a link opened later', (tester) async {
    await pump(tester, _Server({}));

    linkedCode.value = 'DBDD-1C9C';
    await tester.pump();

    expect(fieldText(tester, _code), 'DBDD-1C9C');
  });

  testWidgets('joins with a typed code and remembers it', (tester) async {
    final server = _Server({'/join': _grant});
    await pump(tester, server);

    await tester.enterText(_name, '  Ana ');
    await tester.enterText(_code, 'dbdd 1c9c');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(server.requests.single.$1, '/join');
    expect(server.requests.single.$2, {'code': 'DBDD-1C9C', 'name': 'Ana'});
    expect(connected.single.token, 'header.payload.signature');
    expect(memory.last.code, 'DBDD-1C9C');
    expect(memory.last.name, 'Ana');
  });

  testWidgets('joins with a pasted invite link', (tester) async {
    final server = _Server({'/join': _grant});
    await pump(tester, server);

    await tester.enterText(_name, 'Ana');
    await tester.enterText(_code, 'https://api.example.dev/j/DBDD-1C9C');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(connected.single.room, 'DBDD-1C9C');
  });

  testWidgets('creates a room and joins it', (tester) async {
    final server = _Server({
      '/rooms': (_) => _json({
        'code': 'NEW0-R00M',
        'link': 'https://api.example.dev/j/NEW0-R00M',
      }, 201),
      '/join': _grant,
    });
    await pump(tester, server);

    await tester.enterText(_name, 'Ana');
    await tester.tap(find.text('Criar sala'));
    await tester.pumpAndSettle();

    expect(server.requests.map((r) => r.$1), ['/rooms', '/join']);
    expect(server.requests.last.$2['code'], 'NEW0-R00M');
    expect(connected.single.room, 'NEW0-R00M');
    expect(memory.last.code, 'NEW0-R00M');
  });

  testWidgets('asks for a name before calling the API', (tester) async {
    final server = _Server({});
    await pump(tester, server);

    await tester.enterText(_code, 'DBDD-1C9C');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(tester.widget<Text>(_error).data, contains('nome'));

    await tester.tap(find.text('Criar sala'));
    await tester.pump();
    expect(server.requests, isEmpty);
  });

  testWidgets('rejects a mistyped code without calling the API', (
    tester,
  ) async {
    final server = _Server({});
    await pump(tester, server);

    await tester.enterText(_name, 'Ana');
    await tester.enterText(_code, 'DBDD-1C9U');
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(tester.widget<Text>(_error).data, contains('código não existe'));
    expect(server.requests, isEmpty);
  });

  final apiErrors = {
    'servidor do KOracle não respondeu': http.Response('<html>', 502),
    'nome não serve': _json({'error': 'invalid_name'}, 400),
    'Espere um minuto': _json({'error': 'rate_limited'}, 429),
    'sem configuração': _json({'error': 'misconfigured'}, 500),
    'código não existe': _json({'error': 'invalid_code'}, 400),
  };
  for (final MapEntry(key: message, value: response) in apiErrors.entries) {
    testWidgets('explains "$message"', (tester) async {
      await pump(tester, _Server({'/join': (_) => response}));

      await tester.enterText(_name, 'Ana');
      await tester.enterText(_code, 'DBDD-1C9C');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(_error).data, contains(message));
      expect(connected, isEmpty);
      expect(find.text('Entrar'), findsOneWidget);
    });
  }

  testWidgets('explains a failure to connect to LiveKit', (tester) async {
    await pump(
      tester,
      _Server({'/join': _grant}),
      connect: (_) async => throw Exception('websocket closed'),
    );

    await tester.enterText(_name, 'Ana');
    await tester.enterText(_code, 'DBDD-1C9C');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    final error = tester.widget<Text>(_error).data!;
    expect(error, contains('conectar na sala'));
    expect(error, isNot(contains('websocket')));
  });
}
