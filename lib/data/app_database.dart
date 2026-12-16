import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Одна база SQLite на устройство. Остальные таблицы из ТЗ добавляются по этапам через миграции.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _fileName = 'lanix.db';
  static const _version = 1;

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, _fileName),
      version: _version,
      onCreate: _createV1,
    );
    return AppDatabase._(db);
  }

  static Future<void> _createV1(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        class_name TEXT NOT NULL,
        salt TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE messages (
        id TEXT PRIMARY KEY,
        chat_id TEXT NOT NULL,
        seq INTEGER NOT NULL DEFAULT 0,
        from_id TEXT NOT NULL,
        from_name TEXT NOT NULL,
        text TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        status TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_messages_chat_seq ON messages (chat_id, seq)',
    );
  }
}
