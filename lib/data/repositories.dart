import 'dart:isolate';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../core/password_hasher.dart';
import 'models.dart';

class ProfileRepository {
  ProfileRepository(this._db);

  final Database _db;

  Future<LocalProfile?> currentProfile() async {
    final rows = await _db.query('users', orderBy: 'created_at ASC', limit: 1);
    return rows.isEmpty ? null : LocalProfile.fromRow(rows.first);
  }

  /// Создаёт локальный профиль. Пароль хешируется в отдельном изоляте, сам пароль не сохраняется.
  Future<LocalProfile> createProfile({
    required String name,
    required String className,
    required String password,
  }) async {
    final salt = PasswordHasher.newSalt();
    final hash = await Isolate.run(() => PasswordHasher.hash(password, salt));
    final profile = LocalProfile(
      id: Uuid().v4(),
      name: name,
      className: className,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.insert('users', {
      'id': profile.id,
      'name': profile.name,
      'class_name': profile.className,
      'salt': salt,
      'password_hash': hash,
      'created_at': profile.createdAt,
    });
    return profile;
  }
}

class MessageRepository {
  MessageRepository(this._db);

  final Database _db;

  /// На этапе 1 — один тестовый чат. Настоящие группы появятся на этапе 3.
  static const chatId = 'lan-test';

  Future<List<ChatMessage>> loadAll() async {
    final rows = await _db.query(
      'messages',
      where: 'chat_id = ?',
      whereArgs: [chatId],
    );
    return rows.map(ChatMessage.fromRow).toList();
  }

  /// Сохраняет или обновляет сообщение (по id, повторы не появляются дважды).
  Future<void> save(ChatMessage message) async {
    await _db.insert(
      'messages',
      message.toRow(chatId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Сервер организатора: присваивает следующий номер (seq) и сохраняет сообщение.
  Future<ChatMessage> saveWithNextSeq(ChatMessage message) {
    return _db.transaction((txn) async {
      // Повтор того же сообщения (тот же id) не получает новый номер
      final same = await txn.query(
        'messages',
        where: 'id = ?',
        whereArgs: [message.id],
        limit: 1,
      );
      if (same.isNotEmpty && (same.first['seq'] as int) > 0) {
        return ChatMessage.fromRow(same.first);
      }
      final rows = await txn.rawQuery(
        'SELECT COALESCE(MAX(seq), 0) + 1 AS next FROM messages WHERE chat_id = ?',
        [chatId],
      );
      final stored = message.copyWith(
        seq: rows.first['next'] as int,
        status: MessageStatus.sent,
      );
      await txn.insert(
        'messages',
        stored.toRow(chatId),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return stored;
    });
  }

  /// После перезапуска сообщения, которые не успели уйти, помечаются как ошибка.
  Future<void> markPendingAsFailed() async {
    await _db.update(
      'messages',
      {'status': MessageStatus.failed.name},
      where: 'status = ?',
      whereArgs: [MessageStatus.sending.name],
    );
  }
}
