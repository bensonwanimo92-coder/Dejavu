import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firestore-native message interactions. This keeps core chat actions usable
/// on Firebase Spark without depending on callable Cloud Functions.
class ChatInteractionService {
  ChatInteractionService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid => _auth.currentUser?.uid ?? (throw StateError('Sign in first.'));

  DocumentReference<Map<String, dynamic>> _conversation(String id) =>
      _db.collection('conversations').doc(id);

  Future<void> reply({
    required String conversationId,
    required String messageId,
    required String text,
  }) async {
    final body = text.trim();
    if (conversationId.isEmpty || messageId.isEmpty || body.isEmpty || body.length > 4000) {
      throw ArgumentError('Invalid reply.');
    }
    final uid = _uid;
    final conversation = _conversation(conversationId);
    final parent = conversation.collection('messages').doc(messageId);
    final reply = conversation.collection('messages').doc();
    await _db.runTransaction((tx) async {
      final chat = await tx.get(conversation);
      final original = await tx.get(parent);
      final members = chat.data()?['members'] as List<dynamic>? ?? const [];
      if (!chat.exists || !members.contains(uid) || !original.exists) {
        throw StateError('Conversation or replied message is unavailable.');
      }
      final parentData = original.data() ?? {};
      final parentText = parentData['text'] as String? ?? '';
      final parentCaption = parentData['caption'] as String? ?? '';
      final quoted = parentText.isNotEmpty ? parentText : parentCaption.isNotEmpty ? parentCaption : '[Media]';
      tx.set(reply, {
        'senderId': uid,
        'text': body,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'sent',
        'replyToId': messageId,
        'replyToText': quoted.length > 500 ? quoted.substring(0, 500) : quoted,
      });
      tx.update(conversation, {
        'lastMessage': body,
        'lastSenderId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> pin({
    required String conversationId,
    required String messageId,
    required bool pinned,
  }) async {
    if (conversationId.isEmpty || messageId.isEmpty) throw ArgumentError('Invalid message identifiers.');
    final uid = _uid;
    final message = _conversation(conversationId).collection('messages').doc(messageId);
    await _db.runTransaction((tx) async {
      final chat = await tx.get(_conversation(conversationId));
      final snapshot = await tx.get(message);
      final members = chat.data()?['members'] as List<dynamic>? ?? const [];
      if (!chat.exists || !members.contains(uid) || !snapshot.exists) {
        throw StateError('Message is unavailable.');
      }
      tx.update(message, {
        'pinned': pinned,
        'pinnedBy': uid,
        'pinnedAt': pinned ? FieldValue.serverTimestamp() : null,
      });
    });
  }

  Future<void> toggleReaction({
    required String conversationId,
    required String messageId,
    required String emoji,
  }) async {
    const allowed = {'👍', '❤️', '😂', '😮', '😢', '🙏', '🔥', '🎉'};
    if (conversationId.isEmpty || messageId.isEmpty || !allowed.contains(emoji)) {
      throw ArgumentError('Unsupported reaction.');
    }
    final uid = _uid;
    final message = _conversation(conversationId).collection('messages').doc(messageId);
    final reaction = message.collection('reactions').doc(uid);
    await _db.runTransaction((tx) async {
      final chat = await tx.get(_conversation(conversationId));
      final messageSnapshot = await tx.get(message);
      final existing = await tx.get(reaction);
      final members = chat.data()?['members'] as List<dynamic>? ?? const [];
      if (!chat.exists || !members.contains(uid) || !messageSnapshot.exists) {
        throw StateError('Message is unavailable.');
      }
      if (existing.exists && existing.data()?['emoji'] == emoji) {
        tx.delete(reaction);
      } else {
        tx.set(reaction, {
          'uid': uid,
          'emoji': emoji,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
