import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/outbox_item.dart';
import 'local/outbox_database.dart';

/// Explicitly invoked synchronizer. Idempotent Firestore document IDs mean a
/// retry cannot create duplicate messages. It requires authenticated membership.
class OutboxSender {
  OutboxSender({FirebaseFirestore? firestore, OutboxDatabase? local})
      : _db = firestore ?? FirebaseFirestore.instance,
        _local = local ?? OutboxDatabase.instance;

  final FirebaseFirestore _db;
  final OutboxDatabase _local;

  Future<int> sendDue({int batchSize = 20}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 0;
    final items = await _local.due(uid, limit: batchSize);
    var sent = 0;
    for (final item in items) {
      if (item.accountId != uid) continue;
      try {
        final conversation = _db.collection('conversations').doc(item.conversationId);
        final message = conversation.collection('messages').doc(item.id);
        await _db.runTransaction((tx) async {
          final conversationSnap = await tx.get(conversation);
          final members = (conversationSnap.data()?['members'] as List<dynamic>?) ?? const [];
          if (!conversationSnap.exists || !members.contains(uid)) {
            throw StateError('Conversation access denied');
          }
          final messageSnap = await tx.get(message);
          if (!messageSnap.exists) {
            tx.set(message, {
              'senderId': uid,
              'text': item.body,
              'createdAt': FieldValue.serverTimestamp(),
              'status': 'sent',
            });
            tx.set(conversation, {
              'lastMessage': item.body,
              'lastSenderId': uid,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        });
        await _local.remove(uid, item.id);
        sent++;
      } catch (error) {
        await _local.recordFailure(item, error);
      }
    }
    return sent;
  }
}
