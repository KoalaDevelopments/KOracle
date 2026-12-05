import 'package:shared_preferences/shared_preferences.dart';

/// The last code and name someone joined with, to fill the join screen.
class LastJoin {
  const LastJoin({this.code, this.name});

  final String? code;
  final String? name;
}

/// Remembers the last code and name between runs.
abstract interface class JoinMemory {
  Future<LastJoin> load();

  Future<void> save({required String code, required String name});
}

/// [JoinMemory] over `shared_preferences`.
class PreferencesJoinMemory implements JoinMemory {
  PreferencesJoinMemory([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _codeKey = 'join.lastCode';
  static const _nameKey = 'join.lastName';

  final SharedPreferencesAsync _preferences;

  @override
  Future<LastJoin> load() async => LastJoin(
    code: await _preferences.getString(_codeKey),
    name: await _preferences.getString(_nameKey),
  );

  @override
  Future<void> save({required String code, required String name}) async {
    await _preferences.setString(_codeKey, code);
    await _preferences.setString(_nameKey, name);
  }
}
