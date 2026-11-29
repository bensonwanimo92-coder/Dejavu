import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../models/outbox_item.dart';
import 'local/outbox_database.dart';

/// Places a text message in durable storage before any network request.
/// The caller can safely show it as queued and invoke OutboxSender when online.
class MessageOutbox {
  MessageOutbox({OutboxDatabase? database}) : _database = database ?? OutboxDatabase.instance;
  final OutboxDatabase _database;

  Future<OutboxItem> queueText({required String conversationId, required String text}) async {
    final accountId = FirebaseAuth.instance.currentUser?.uid;
    if (accountId == null) throw StateError('Sign in to send messages');
    final body = text.trim();
    if (body.isEmpty) throw ArgumentError('Message is empty');
    if (body.length > 4000) throw ArgumentError('Message exceeds 4000 characters');
    final item = OutboxItem(id: const Uuid().v4(), accountId: accountId,
      conversationId: conversationId, body: body,
      createdAtMs: DateTime.now().millisecondsSinceEpoch);
    await _database.enqueue(item);
    return item;
  }
}
