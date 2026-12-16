import 'dart:convert';

import '../data/models.dart';

/// Формат кадров WebSocket: JSON, поле "t" — тип кадра.
abstract final class Wire {
  /// клиент → сервер: кто подключился (uid, name)
  static const hello = 'hello';

  /// сервер → клиент: вход принят
  static const welcome = 'welcome';

  /// сообщение: клиент → сервер; сервер → все участники, уже с номером seq
  static const chat = 'chat';

  /// служебная строка для журнала
  static const system = 'system';
}

String encodeFrame(Map<String, Object?> frame) => jsonEncode(frame);

/// Разбор входящего кадра. Некорректные данные возвращаются как null и игнорируются.
Map<String, dynamic>? decodeFrame(Object? raw) {
  if (raw is! String || raw.length > 64 * 1024) return null;
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

/// Сообщение из кадра типа chat. Возвращает null, если поля не подходят.
ChatMessage? chatFromFrame(Map<String, dynamic> frame) {
  final id = frame['id'];
  final seq = frame['seq'];
  final fromId = frame['fromId'];
  final fromName = frame['fromName'];
  final text = frame['text'];
  final ts = frame['ts'];
  if (id is! String ||
      seq is! int ||
      fromId is! String ||
      fromName is! String ||
      text is! String ||
      ts is! int) {
    return null;
  }
  return ChatMessage(
    id: id,
    seq: seq,
    fromId: fromId,
    fromName: fromName,
    text: text,
    createdAt: ts,
    status: MessageStatus.sent,
  );
}
