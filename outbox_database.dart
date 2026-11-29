import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../../models/outbox_item.dart';

/// SQLite outbox persistence. Each row belongs to a Firebase account UID.
/// This service does not automatically transmit messages or contain credentials.
class OutboxDatabase {
  OutboxDatabase._();
  static final OutboxDatabase instance = OutboxDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(p.join(root, 'dejavu_outbox.db'), version: 1,
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE outbox (
          id TEXT PRIMARY KEY, account_id TEXT NOT NULL, conversation_id TEXT NOT NULL,
          body TEXT NOT NULL, created_at_ms INTEGER NOT NULL, attempts INTEGER NOT NULL DEFAULT 0,
          next_attempt_at_ms INTEGER NOT NULL DEFAULT 0, last_error TEXT
        )''');
        await db.execute('CREATE INDEX outbox_account_due ON outbox(account_id, next_attempt_at_ms, created_at_ms)');
      });
    return _db!;
  }

  Future<void> enqueue(OutboxItem item) async {
    final db = await database;
    await db.insert('outbox', item.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<OutboxItem>> due(String accountId, {int limit = 30}) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await db.query('outbox', where: 'account_id = ? AND next_attempt_at_ms <= ?',
      whereArgs: [accountId, now], orderBy: 'created_at_ms ASC', limit: limit);
    return rows.map(OutboxItem.fromMap).toList();
  }

  Future<void> remove(String accountId, String id) async {
    final db = await database;
    await db.delete('outbox', where: 'account_id = ? AND id = ?', whereArgs: [accountId, id]);
  }

  /// Failure schedule: exponential backoff capped at 6 hours with deterministic
  /// bounded jitter based on message ID, avoiding synchronized retry storms.
  Future<void> recordFailure(OutboxItem item, Object error) async {
    final attempts = item.attempts + 1;
    final boundedAttempt = attempts.clamp(1, 10).toInt();
    final baseSeconds = (15 * (1 << (boundedAttempt - 1))).clamp(15, 21600).toInt();
    final jitter = item.id.hashCode.abs() % 11;
    final delay = (baseSeconds + jitter).clamp(15, 21600).toInt();
    final db = await database;
    await db.update('outbox', {
      'attempts': attempts,
      'next_attempt_at_ms': DateTime.now().millisecondsSinceEpoch + delay * 1000,
      'last_error': error.toString().substring(0, error.toString().length.clamp(0, 240).toInt()),
    }, where: 'account_id = ? AND id = ?', whereArgs: [item.accountId, item.id]);
  }

  Future<void> retryNow(String accountId, String id) async {
    final db = await database;
    await db.update('outbox', {'next_attempt_at_ms': 0, 'last_error': null},
      where: 'account_id = ? AND id = ?', whereArgs: [accountId, id]);
  }

  Future<List<Map<String, Object?>>> pendingByConversation(String accountId) async {
    final db = await database;
    return db.rawQuery('SELECT conversation_id, COUNT(*) AS pending_count, MIN(created_at_ms) AS oldest_created_at_ms, MAX(attempts) AS max_attempts FROM outbox WHERE account_id = ? GROUP BY conversation_id ORDER BY oldest_created_at_ms ASC', [accountId]);
  }

  Future<List<OutboxItem>> pendingForConversation(String accountId, String conversationId) async {
    final db = await database;
    final rows = await db.query('outbox', where: 'account_id = ? AND conversation_id = ?', whereArgs: [accountId, conversationId], orderBy: 'created_at_ms ASC');
    return rows.map(OutboxItem.fromMap).toList();
  }

  Future<int> count(String accountId) async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM outbox WHERE account_id = ?', [accountId]);
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  /// Call during logout only after the user confirms they want queued drafts removed.
  Future<void> clearAccount(String accountId) async {
    final db = await database;
    await db.delete('outbox', where: 'account_id = ?', whereArgs: [accountId]);
  }
}
