import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Where the KOracle API (KOracleServer) runs. Set when building:
/// `--dart-define=KORACLE_SERVER_URL=https://koracle-server.<sub>.workers.dev`
const koracleServerUrl = String.fromEnvironment(
  'KORACLE_SERVER_URL',
  defaultValue: 'http://localhost:8787',
);

/// Why a call to the API failed, for the app to explain it.
enum KoracleApiFailure {
  /// No answer: no internet, the server is down, or it took too long.
  unreachable,

  /// The server does not read this as a room code.
  invalidCode,

  /// The server refused the display name.
  invalidName,

  /// Too many requests from this network in the last minute.
  rateLimited,

  /// The server is missing its LiveKit configuration.
  misconfigured,

  /// Any other answer: a server error or a body the app can't read.
  unexpected,
}

class KoracleApiException implements Exception {
  const KoracleApiException(this.failure, [this.detail]);

  final KoracleApiFailure failure;

  /// What went wrong, for logs. Never holds a token.
  final String? detail;

  @override
  String toString() => 'KoracleApiException(${failure.name}, $detail)';
}

/// A room the API just created.
class RoomInvite {
  const RoomInvite({required this.code, required this.link});

  /// `XXXX-XXXX`.
  final String code;

  /// The invite page, `https://<api>/j/XXXX-XXXX`, to paste in a chat.
  final String link;
}

/// What the app needs to connect to a room.
class JoinGrant {
  const JoinGrant({
    required this.url,
    required this.token,
    required this.room,
    required this.name,
  });

  /// The LiveKit server, `wss://...`.
  final String url;

  /// A LiveKit access token for [room]. Never log it.
  final String token;

  /// The room code, `XXXX-XXXX`.
  final String room;

  /// The display name as the server normalized it.
  final String name;
}

/// Client for the KOracle API: `POST /rooms` and `POST /join`.
class KoracleApi {
  KoracleApi({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final Uri baseUrl;
  final Duration timeout;
  final http.Client _client;

  /// The invite page for [code], the same link `POST /rooms` returns.
  String inviteLink(String code) => _resolve('j/$code').toString();

  /// `POST /rooms`: a new room code and its invite link.
  Future<RoomInvite> createRoom() async {
    final body = await _post('rooms', null, expected: 201);
    final code = body['code'];
    final link = body['link'];
    if (code is! String || link is! String) {
      throw const KoracleApiException(
        KoracleApiFailure.unexpected,
        'POST /rooms without code or link',
      );
    }
    return RoomInvite(code: code, link: link);
  }

  /// `POST /join`: a LiveKit URL and token for [code] under [name].
  Future<JoinGrant> join({required String code, required String name}) async {
    final body = await _post('join', {
      'code': code,
      'name': name,
    }, expected: 200);
    final url = body['url'];
    final token = body['token'];
    final room = body['room'];
    final grantedName = body['name'];
    if (url is! String ||
        token is! String ||
        room is! String ||
        grantedName is! String) {
      throw const KoracleApiException(
        KoracleApiFailure.unexpected,
        'POST /join without url, token, room or name',
      );
    }
    return JoinGrant(url: url, token: token, room: room, name: grantedName);
  }

  void close() => _client.close();

  Uri _resolve(String path) {
    final base = baseUrl.path.endsWith('/')
        ? baseUrl
        : baseUrl.replace(path: '${baseUrl.path}/');
    return base.resolve(path);
  }

  Future<Map<String, Object?>> _post(
    String path,
    Map<String, Object?>? body, {
    required int expected,
  }) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            _resolve(path),
            headers: {
              'accept': 'application/json',
              if (body != null) 'content-type': 'application/json',
            },
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw KoracleApiException(KoracleApiFailure.unreachable, 'timeout');
    } on http.ClientException catch (error) {
      throw KoracleApiException(KoracleApiFailure.unreachable, error.message);
    }
    final decoded = _decode(response);
    if (response.statusCode == expected && decoded != null) return decoded;
    throw KoracleApiException(
      _failureFor(response.statusCode, decoded?['error']),
      'HTTP ${response.statusCode}',
    );
  }

  static Map<String, Object?>? _decode(http.Response response) {
    try {
      final value = jsonDecode(utf8.decode(response.bodyBytes));
      return value is Map<String, Object?> ? value : null;
    } on FormatException {
      return null;
    }
  }

  static KoracleApiFailure _failureFor(int status, Object? error) {
    switch (error) {
      case 'invalid_code':
        return KoracleApiFailure.invalidCode;
      case 'invalid_name':
        return KoracleApiFailure.invalidName;
      case 'rate_limited':
        return KoracleApiFailure.rateLimited;
      case 'misconfigured':
        return KoracleApiFailure.misconfigured;
    }
    if (status == 429) return KoracleApiFailure.rateLimited;
    // A gateway in front of a Worker that is down answers 5xx without our
    // JSON: to the person, that's the same as no answer.
    if (status >= 500) return KoracleApiFailure.unreachable;
    return KoracleApiFailure.unexpected;
  }
}
