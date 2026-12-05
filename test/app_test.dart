import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koracle/src/app.dart';
import 'package:koracle/src/join/join_memory.dart';
import 'package:koracle/src/join/koracle_api.dart';
import 'package:material_ui/material_ui.dart';

class _Memory implements JoinMemory {
  @override
  Future<LastJoin> load() async => const LastJoin();

  @override
  Future<void> save({required String code, required String name}) async {}
}

void main() {
  testWidgets('a koracle:// link fills the code on the join screen', (
    tester,
  ) async {
    final links = StreamController<Uri>();
    addTearDown(links.close);
    await tester.pumpWidget(
      KOracleApp(
        api: KoracleApi(
          baseUrl: Uri.parse('https://api.example.dev'),
          client: MockClient((_) async => http.Response('', 404)),
        ),
        memory: _Memory(),
        links: links.stream,
      ),
    );
    await tester.pumpAndSettle();
    final code = find.byKey(const Key('join.code'));
    String text() => tester.widget<TextField>(code).controller!.text;

    links.add(Uri.parse('koracle://join/dbdd-1c9c'));
    await tester.pump();
    expect(text(), 'DBDD-1C9C');

    links.add(Uri.parse('koracle://settings'));
    await tester.pump();
    expect(text(), 'DBDD-1C9C');
  });
}
