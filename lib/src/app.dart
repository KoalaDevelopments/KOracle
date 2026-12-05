import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:koracle_engine/koracle_engine.dart';

import 'join/join_memory.dart';
import 'join/koracle_api.dart';
import 'join/room_code.dart';
import 'join_screen.dart';
import 'room_screen.dart';
import 'theme.dart';

class KOracleApp extends StatefulWidget {
  const KOracleApp({
    super.key,
    required this.api,
    required this.memory,
    this.links = const Stream.empty(),
  });

  final KoracleApi api;
  final JoinMemory memory;

  /// Links that opened the app or reached it while open, such as
  /// `koracle://join/XXXX-XXXX`.
  final Stream<Uri> links;

  @override
  State<KOracleApp> createState() => _KOracleAppState();
}

class _KOracleAppState extends State<KOracleApp> {
  final _room = KoracleRoom();
  final _linkedCode = ValueNotifier<String?>(null);
  StreamSubscription<Uri>? _links;
  String? _roomCode;

  @override
  void initState() {
    super.initState();
    _links = widget.links.listen(_openLink);
  }

  @override
  void dispose() {
    _links?.cancel();
    _linkedCode.dispose();
    _room.dispose();
    super.dispose();
  }

  void _openLink(Uri link) {
    // Inside a room, the code waits on the join screen for when they leave.
    if (roomCodeFromLink(link) case final code?) _linkedCode.value = code;
  }

  Future<void> _connect(JoinGrant grant) async {
    // Set first: the room notifies as it connects, and the room screen
    // shows the code from its first frame.
    _roomCode = grant.room;
    await _room.join(url: grant.url, token: grant.token);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KOracle',
      debugShowCheckedModeBanner: false,
      theme: koracleTheme(),
      home: ListenableBuilder(
        listenable: _room,
        builder: (context, _) => _room.isConnected
            ? RoomScreen(
                room: _room,
                code: _roomCode,
                inviteLink: _roomCode == null
                    ? null
                    : widget.api.inviteLink(_roomCode!),
              )
            : JoinScreen(
                api: widget.api,
                memory: widget.memory,
                connect: _connect,
                linkedCode: _linkedCode,
              ),
      ),
    );
  }
}
