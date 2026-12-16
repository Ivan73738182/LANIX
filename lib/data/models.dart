enum MessageStatus { sending, sent, failed }

class LocalProfile {
  const LocalProfile({
    required this.id,
    required this.name,
    required this.className,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String className;
  final int createdAt;

  factory LocalProfile.fromRow(Map<String, Object?> row) => LocalProfile(
        id: row['id'] as String,
        name: row['name'] as String,
        className: row['class_name'] as String,
        createdAt: row['created_at'] as int,
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.seq,
    required this.fromId,
    required this.fromName,
    required this.text,
    required this.createdAt,
    required this.status,
  });

  final String id;

  /// Номер, который присвоил сервер организатора. 0 — сообщение ещё не подтверждено.
  final int seq;
  final String fromId;
  final String fromName;
  final String text;

  /// Время создания, миллисекунды.
  final int createdAt;
  final MessageStatus status;

  ChatMessage copyWith({int? seq, MessageStatus? status}) => ChatMessage(
        id: id,
        seq: seq ?? this.seq,
        fromId: fromId,
        fromName: fromName,
        text: text,
        createdAt: createdAt,
        status: status ?? this.status,
      );

  Map<String, Object?> toRow(String chatId) => {
        'id': id,
        'chat_id': chatId,
        'seq': seq,
        'from_id': fromId,
        'from_name': fromName,
        'text': text,
        'created_at': createdAt,
        'status': status.name,
      };

  factory ChatMessage.fromRow(Map<String, Object?> row) => ChatMessage(
        id: row['id'] as String,
        seq: row['seq'] as int,
        fromId: row['from_id'] as String,
        fromName: row['from_name'] as String,
        text: row['text'] as String,
        createdAt: row['created_at'] as int,
        status: MessageStatus.values.byName(row['status'] as String),
      );
}
