import 'dart:io';

import 'protocol.dart';

/// Одно WebSocket-подключение к серверу группы.
class LanClient {
  LanClient({required this.onFrame, required this.onClosed});

  final void Function(Map<String, dynamic> frame) onFrame;

  /// Вызывается, когда связь оборвалась сама. При ручном отключении не вызывается.
  final void Function() onClosed;

  WebSocket? _socket;

  bool get isConnected => _socket?.readyState == WebSocket.open;

  Future<void> connect({
    required String host,
    required int port,
    required Map<String, Object?> hello,
  }) async {
    final socket = await WebSocket.connect('ws://$host:$port/ws')
        .timeout(const Duration(seconds: 6));
    socket.pingInterval = const Duration(seconds: 5); // обрыв видим примерно за 10 с
    _socket = socket;
    socket.listen(
      (raw) {
        final frame = decodeFrame(raw);
        if (frame != null) onFrame(frame);
      },
      onDone: _handleClosed,
      onError: (Object _) => _handleClosed(),
      cancelOnError: true,
    );
    socket.add(encodeFrame(hello));
  }

  void send(String frame) {
    final socket = _socket;
    if (socket != null && socket.readyState == WebSocket.open) {
      socket.add(frame);
    }
  }

  Future<void> close() async {
    final socket = _socket;
    _socket = null; // сначала сбрасываем, чтобы onDone не принял это за обрыв
    await socket?.close();
  }

  void _handleClosed() {
    if (_socket == null) return;
    _socket = null;
    onClosed();
  }
}
