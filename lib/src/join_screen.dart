import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kodev_ui/kodev_ui.dart';

import 'join/display_name.dart';
import 'join/join_memory.dart';
import 'join/koracle_api.dart';
import 'join/room_code.dart';

/// Connects to the room in [JoinGrant]. Throws when LiveKit can't be reached.
typedef ConnectToRoom = Future<void> Function(JoinGrant grant);

/// The first screen: a name, a room code, and "Criar sala" or "Entrar".
class JoinScreen extends StatefulWidget {
  const JoinScreen({
    super.key,
    required this.api,
    required this.memory,
    required this.connect,
    required this.linkedCode,
  });

  final KoracleApi api;
  final JoinMemory memory;
  final ConnectToRoom connect;

  /// The code of the last `koracle://join/...` link opened, filled in the
  /// code field as it arrives.
  final ValueListenable<String?> linkedCode;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

enum _Busy { creating, joining }

class _JoinScreenState extends State<JoinScreen> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  _Busy? _busy;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.linkedCode.addListener(_fillLinkedCode);
    _restore();
  }

  @override
  void didUpdateWidget(JoinScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.linkedCode != widget.linkedCode) {
      oldWidget.linkedCode.removeListener(_fillLinkedCode);
      widget.linkedCode.addListener(_fillLinkedCode);
    }
  }

  @override
  void dispose() {
    widget.linkedCode.removeListener(_fillLinkedCode);
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final LastJoin last;
    try {
      last = await widget.memory.load();
    } catch (_) {
      // Nothing saved is the same as nothing to fill.
      return;
    }
    if (!mounted) return;
    if (_name.text.isEmpty) _name.text = last.name ?? '';
    // A link opened the app: its code wins over the last one.
    final code = widget.linkedCode.value ?? last.code;
    if (_code.text.isEmpty) _code.text = code ?? '';
  }

  void _fillLinkedCode() {
    final code = widget.linkedCode.value;
    if (code == null || _busy != null) return;
    setState(() {
      _code.text = code;
      _error = null;
    });
  }

  String? _validName() {
    final name = normalizeDisplayName(_name.text);
    if (name == null) {
      setState(
        () =>
            _error = 'Digite um nome de até $displayNameMaxLength caracteres.',
      );
    }
    return name;
  }

  Future<void> _create() async {
    final name = _validName();
    if (name == null) return;
    await _run(_Busy.creating, () async {
      final invite = await widget.api.createRoom();
      return widget.api.join(code: invite.code, name: name);
    });
  }

  Future<void> _join() async {
    final name = _validName();
    if (name == null) return;
    final code = roomCodeFromInput(_code.text);
    if (code == null) {
      setState(() => _error = _invalidCodeMessage);
      return;
    }
    await _run(_Busy.joining, () => widget.api.join(code: code, name: name));
  }

  Future<void> _run(_Busy busy, Future<JoinGrant> Function() grant) async {
    setState(() {
      _busy = busy;
      _error = null;
    });
    String? error;
    try {
      final granted = await grant();
      if (!mounted) return;
      _code.text = granted.room;
      // Saving is a convenience: a full disk must not keep anyone out.
      await widget.memory
          .save(code: granted.room, name: granted.name)
          .catchError((_) {});
      try {
        await widget.connect(granted);
      } catch (_) {
        error =
            'Não foi possível conectar na sala. '
            'Confira a internet e tente de novo.';
      }
    } on KoracleApiException catch (exception) {
      error = _messageFor(exception.failure);
    }
    if (!mounted) return;
    setState(() {
      _busy = null;
      _error = error;
    });
  }

  static const _invalidCodeMessage =
      'Esse código não existe. Ele tem 8 letras e números, como DBDD-1C9C.';

  static String _messageFor(KoracleApiFailure failure) => switch (failure) {
    KoracleApiFailure.unreachable =>
      'O servidor do KOracle não respondeu. '
          'Confira a internet e tente de novo.',
    KoracleApiFailure.invalidCode => _invalidCodeMessage,
    KoracleApiFailure.invalidName =>
      'Esse nome não serve. Use letras, números ou emojis, '
          'até $displayNameMaxLength caracteres.',
    KoracleApiFailure.rateLimited =>
      'Muitas tentativas seguidas. Espere um minuto e tente de novo.',
    KoracleApiFailure.misconfigured =>
      'O servidor do KOracle está sem configuração. Avise quem cuida dele.',
    KoracleApiFailure.unexpected =>
      'O servidor do KOracle respondeu algo inesperado. Tente de novo.',
  };

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    final text = Theme.of(context).textTheme;
    final busy = _busy != null;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(KODevSpace.space6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: KODevKoalita(size: 72, decorative: true)),
                  const SizedBox(height: KODevSpace.space6),
                  Text(
                    'KOracle',
                    textAlign: TextAlign.center,
                    style: text.headlineMedium,
                  ),
                  const SizedBox(height: KODevSpace.space2),
                  Text(
                    'Crie uma sala ou entre com o código de um amigo.',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: colors.inkMuted),
                  ),
                  const SizedBox(height: KODevSpace.space6),
                  TextField(
                    key: const Key('join.name'),
                    controller: _name,
                    enabled: !busy,
                    autofocus: true,
                    maxLength: displayNameMaxLength,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Seu nome',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: KODevSpace.space3),
                  TextField(
                    key: const Key('join.code'),
                    controller: _code,
                    enabled: !busy,
                    onSubmitted: (_) => _join(),
                    decoration: const InputDecoration(
                      labelText: 'Código da sala',
                      hintText: 'XXXX-XXXX ou o link do convite',
                    ),
                  ),
                  const SizedBox(height: KODevSpace.space3),
                  FilledButton(
                    onPressed: busy ? null : _join,
                    child: Text(
                      _busy == _Busy.joining ? 'Entrando...' : 'Entrar',
                    ),
                  ),
                  const SizedBox(height: KODevSpace.space2),
                  OutlinedButton(
                    onPressed: busy ? null : _create,
                    child: Text(
                      _busy == _Busy.creating ? 'Criando...' : 'Criar sala',
                    ),
                  ),
                  if (_error case final error?) ...[
                    const SizedBox(height: KODevSpace.space3),
                    Text(
                      error,
                      key: const Key('join.error'),
                      style: text.bodySmall?.copyWith(color: colors.danger),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
