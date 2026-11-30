import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Owner-authorized message editing and deletion using Firestore-native writes.
class MessageActionsService {
  MessageActionsService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> _message(String conversationId, String messageId) {
    if (conversationId.isEmpty || messageId.isEmpty) throw ArgumentError('Invalid message identifiers.');
    return _db.collection('conversations').doc(conversationId)
        .collection('messages').doc(messageId);
  }

  Future<void> edit({
    required String conversationId,
    required String messageId,
    required String text,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in first.');
    final value = text.trim();
    if (value.isEmpty || value.length > 4000) throw ArgumentError('Message must be 1–4,000 characters.');
    final ref = _message(conversationId, messageId);
    final snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?['senderId'] != uid) {
      throw StateError('Only the message sender can edit it.');
    }
    await ref.update({'text': value});
  }

  Future<void> delete({required String conversationId, required String messageId}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in first.');
    final ref = _message(conversationId, messageId);
    final snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?['senderId'] != uid) {
      throw StateError('Only the message sender can delete it.');
    }
    await ref.delete();
  }
}
