import 'dart:io';

import '../core/constants.dart';
import '../data/models.dart';
import 'protocol.dart';

/// Сервер группы на телефоне организатора.
/// Принимает WebSocket на ws://<адрес>:<порт>/ws и рассылает сообщения всем участникам.
/// Схема «звезда»: все сообщения проходят через сервер.
class LanServer {
  LanServer({required this.assignSeq, required this.onLog});

  /// Сохраняет сообщение в базе организатора и возвращает его с присвоенным номером.
  final Future<ChatMessage> Function(ChatMessage message) assignSeq;
  final void Function(String line) onLog;

  HttpServer? _http;
  final Map<WebSocket, _Member> _members = {};

  Future<void> start({int port = kLanPort}) async {
    if (_http != null) return;
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _http = server;
    server.listen(
      _onRequest,
      onError: (Object e) => onLog('Ошибка сервера: $e'),
    );
  }

  Future<void> stop() async {
    final server = _http;
    _http = null;
    final sockets = _members.keys.toList();
    _members.clear();
    for (final socket in sockets) {
      await socket.close();
    }
    await server?.close(force: true);
  }

  Future<void> _onRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _accept(socket);
      return;
    }
    request.response.statusCode = HttpStatus.notFound;
    request.response.write('LANIX');
    await request.response.close();
  }

  void _accept(WebSocket socket) {
    socket.pingInterval = const Duration(seconds: 5);
    _members[socket] = const _Member(id: '', name: '');
    socket.listen(
      (raw) => _onFrame(socket, raw),
      onDone: () => _drop(socket),
      onError: (Object _) => _drop(socket),
      cancelOnError: true,
    );
  }

  void _drop(WebSocket socket) {
    final member = _members.remove(socket);
    if (member == null || member.id.isEmpty) return;
    onLog('${member.name} вышел(а)');
    _broadcast(encodeFrame({
      't': Wire.system,
      'text': '${member.name} вышел(а) из группы',
    }));
  }

  Future<void> _onFrame(WebSocket socket, Object? raw) async {
    final frame = decodeFrame(raw);
    final member = _members[socket];
    if (frame == null || member == null) return;

    switch (frame['t']) {
      case Wire.hello:
        final uid = frame['uid'];
        final rawName = frame['name'];
        if (uid is! String || uid.isEmpty || rawName is! String) return;
        final trimmed = rawName.trim();
        if (trimmed.isEmpty) return;
        final name = trimmed.length > kMaxNameLength
            ? trimmed.substring(0, kMaxNameLength)
            : trimmed;
        _members[socket] = _Member(id: uid, name: name);
        onLog('$name подключился(ась)');
        socket.add(encodeFrame({'t': Wire.welcome, 'server': kAppName}));
        _broadcast(encodeFrame({'t': Wire.system, 'text': '$name в группе'}));
        break;

      case Wire.chat:
        if (member.id.isEmpty) return; // сообщения до hello не принимаем
        final id = frame['id'];
        final text = frame['text'];
        if (id is! String || text is! String) return;
        final clean = text.trim();
        if (clean.isEmpty || clean.length > kMaxTextLength) return;
        final draft = ChatMessage(
          id: id,
          seq: 0,
          fromId: member.id,
          fromName: member.name,
          text: clean,
          createdAt: DateTime.now().millisecondsSinceEpoch,
          status: MessageStatus.sending,
        );
        final stored = await assignSeq(draft);
        _broadcast(encodeFrame({
          't': Wire.chat,
          'id': stored.id,
          'seq': stored.seq,
          'fromId': stored.fromId,
          'fromName': stored.fromName,
          'text': stored.text,
          'ts': stored.createdAt,
        }));
        onLog('${member.name}: сообщение №${stored.seq}');
        break;
    }
  }

  void _broadcast(String frame) {
    for (final entry in _members.entries) {
      if (entry.value.id.isEmpty) continue;
      if (entry.key.readyState == WebSocket.open) entry.key.add(frame);
    }
  }
}

class _Member {
  const _Member({required this.id, required this.name});

  final String id;
  final String name;
}

/// IPv4-адреса телефона без петли. По ним участники подключаются к организатору.
Future<List<String>> localIpv4Addresses() async {
  final interfaces =
      await NetworkInterface.list(type: InternetAddressType.IPv4);
  return [
    for (final iface in interfaces)
      for (final address in iface.addresses)
        '${address.address}  (${iface.name})',
  ];
}
