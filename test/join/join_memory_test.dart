import 'package:flutter_test/flutter_test.dart';
import 'package:koracle/src/join/join_memory.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('loads nothing before the first join', () async {
    final last = await PreferencesJoinMemory().load();
    expect(last.code, isNull);
    expect(last.name, isNull);
  });

  test('loads the last code and name saved', () async {
    await PreferencesJoinMemory().save(code: 'DBDD-1C9C', name: 'Ana');
    await PreferencesJoinMemory().save(code: 'ABCD-EFGH', name: 'Bia');
    final last = await PreferencesJoinMemory().load();
    expect(last.code, 'ABCD-EFGH');
    expect(last.name, 'Bia');
  });
}
