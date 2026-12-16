import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/constants.dart';
import '../../data/models.dart';
import '../../network/lan_client.dart';
import '../../network/lan_server.dart';
import '../../network/protocol.dart';

enum LinkState { offline, connecting, online, lost }

class LanSessionState {
  const LanSessionState({
    this.serverRunning = false,
    this.serverAddresses = const [],
    this.link = LinkState.offline,
    this.linkedTo,
    this.messages = const [],
    this.log = const [],
    this.error,
  });

  final bool serverRunning;
  final List<String> serverAddresses;
  final LinkState link;
  final String? linkedTo;
  final List<ChatMessage> messages;
  final List<String> log;
  final String? error;

  LanSessionState copyWith({
    bool? serverRunning,
    List<String>? serverAddresses,
    LinkState? link,
    String? linkedTo,
    bool clearLinkedTo = false,
    List<ChatMessage>? messages,
    List<String>? log,
    String? error,
    bool clearError = false,
  }) {
    return LanSessionState(
      serverRunning: serverRunning ?? this.serverRunning,
      serverAddresses: serverAddresses ?? this.serverAddresses,
      link: link ?? this.link,
      linkedTo: clearLinkedTo ? null : (linkedTo ?? this.linkedTo),
      messages: messages ?? this.messages,
      log: log ?? this.log,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final lanSessionProvider =
    NotifierProvider<LanSessionController, LanSessionState>(
  LanSessionController.new,
);

/// Состояние тестовой сети: сервер (если это организатор), подключение, сообщения.
class LanSessionController extends Notifier<LanSessionState> {
  LanServer? _server;
  LanClient? _client;

  @override
  LanSessionState build() {
    ref.onDispose(() {
      _server?.stop();
      _client?.close();
    });
    _restoreHistory();
    return const LanSessionState();
  }

  Future<void> _restoreHistory() async {
    final repo = ref.read(messageRepositoryProvider);
    await repo.markPendingAsFailed();
    final saved = await repo.loadAll();
    state = state.copyWith(messages: _sorted(saved));
  }

  // ---------- Организатор ----------

  Future<void> startServer() async {
    if (_server != null) return;
    final server = LanServer(
      assignSeq: (m) => ref.read(messageRepositoryProvider).saveWithNextSeq(m),
      onLog: _log,
    );
    try {
      await server.start();
      _server = server;
      final addresses = await localIpv4Addresses();
      state = state.copyWith(
        serverRunning: true,
        serverAddresses: addresses,
        clearError: true,
      );
      _log('Сервер запущен, порт $kLanPort');
      await connect('$kLoopbackHost:$kLanPort'); // организатор тоже участник группы
    } catch (_) {
      state = state.copyWith(
        error: 'Не удалось запустить сервер: порт $kLanPort занят или сеть недоступна',
      );
    }
  }

  Future<void> stopServer() async {
    await disconnect();
    await _server?.stop();
    _server = null;
    state = state.copyWith(serverRunning: false, serverAddresses: const []);
    _log('Сервер остановлен');
  }

  // ---------- Участник ----------

  Future<void> connect(String rawAddress) async {
    final target = _parseAddress(rawAddress);
    if (target == null) {
      state = state.copyWith(error: 'Адрес в формате 192.168.43.1:$kLanPort');
      return;
    }
    await disconnect();
    final profile = await ref.read(profileRepositoryProvider).currentProfile();
    if (profile == null) return;

    late final LanClient client;
    client = LanClient(
      onFrame: _onFrame,
      onClosed: () => _onLinkClosed(client),
    );
    _client = client;
    state = state.copyWith(
      link: LinkState.connecting,
      linkedTo: '${target.host}:${target.port}',
      clearError: true,
    );
    try {
      await client.connect(
        host: target.host,
        port: target.port,
        hello: {'t': Wire.hello, 'uid': profile.id, 'name': profile.name},
      );
      state = state.copyWith(link: LinkState.online);
      _log('Подключено к ${target.host}:${target.port}');
    } catch (_) {
      if (identical(_client, client)) _client = null;
      state = state.copyWith(
        link: LinkState.offline,
        clearLinkedTo: true,
        error: 'Нет связи с ${target.host}:${target.port}. Проверь Wi-Fi и адрес.',
      );
    }
  }

  Future<void> disconnect() async {
    final client = _client;
    _client = null;
    await client?.close();
    if (state.link != LinkState.offline) {
      state = state.copyWith(link: LinkState.offline, clearLinkedTo: true);
    }
  }

  /// Связь оборвалась сама: неотправленные сообщения получают статус «ошибка».
  Future<void> _onLinkClosed(LanClient closed) async {
    if (!identical(_client, closed)) return;
    _client = null;
    final repo = ref.read(messageRepositoryProvider);
    final updated = <ChatMessage>[];
    for (final m in state.messages) {
      if (m.status == MessageStatus.sending) {
        final failed = m.copyWith(status: MessageStatus.failed);
        await repo.save(failed);
        updated.add(failed);
      } else {
        updated.add(m);
      }
    }
    state = state.copyWith(
      messages: updated,
      link: LinkState.lost,
      clearLinkedTo: true,
      error: 'Соединение потеряно. Неотправленные сообщения помечены ошибкой.',
    );
    _log('Соединение потеряно');
  }

  Future<void> sendText(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    final profile = await ref.read(profileRepositoryProvider).currentProfile();
    if (profile == null) return;
    final draft = ChatMessage(
      id: Uuid().v4(),
      seq: 0,
      fromId: profile.id,
      fromName: profile.name,
      text: text,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      status: MessageStatus.sending,
    );
    final client = _client;
    if (client == null || !client.isConnected) {
      final failed = draft.copyWith(status: MessageStatus.failed);
      await ref.read(messageRepositoryProvider).save(failed);
      state = state.copyWith(
        messages: _withMessage(failed),
        error: 'Нет подключения: сообщение не отправлено',
      );
      return;
    }
    await ref.read(messageRepositoryProvider).save(draft);
    state = state.copyWith(messages: _withMessage(draft), clearError: true);
    client.send(encodeFrame({
      't': Wire.chat,
      'id': draft.id,
      'text': text,
      'ts': draft.createdAt,
    }));
  }

  void _onFrame(Map<String, dynamic> frame) {
    switch (frame['t']) {
      case Wire.chat:
        final message = chatFromFrame(frame);
        if (message == null) break;
        ref.read(messageRepositoryProvider).save(message);
        state = state.copyWith(messages: _withMessage(message));
        break;
      case Wire.system:
        final text = frame['text'];
        if (text is String) _log(text);
        break;
      case Wire.welcome:
        _log('Сервер принял подключение');
        break;
    }
  }

  // ---------- Вспомогательное ----------

  void _log(String line) {
    final lines = [...state.log, line];
    state = state.copyWith(
      log: lines.length > 50 ? lines.sublist(lines.length - 50) : lines,
    );
  }

  /// Сообщение заменяет свою прежнюю версию с тем же id (например, «отправляется» → «отправлено»).
  List<ChatMessage> _withMessage(ChatMessage message) {
    final list = state.messages.where((m) => m.id != message.id).toList()
      ..add(message);
    return _sorted(list);
  }

  /// Подтверждённые сообщения — по номеру seq, неподтверждённые — внизу, по времени.
  List<ChatMessage> _sorted(List<ChatMessage> list) {
    final copy = [...list];
    copy.sort((a, b) {
      final ka = a.seq > 0 ? a.seq : 1 << 62;
      final kb = b.seq > 0 ? b.seq : 1 << 62;
      if (ka != kb) return ka.compareTo(kb);
      return a.createdAt.compareTo(b.createdAt);
    });
    return copy;
  }

  ({String host, int port})? _parseAddress(String raw) {
    final parts = raw.trim().split(':');
    final host = parts.first.trim();
    final port = parts.length > 1 ? int.tryParse(parts[1].trim()) : kLanPort;
    final isIpv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host);
    if (!isIpv4 || port == null || port <= 0 || port > 65535) return null;
    return (host: host, port: port);
  }
}
