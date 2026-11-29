import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Writes recipient-specific receipts. A read receipt is monotonic: it cannot be
/// downgraded to delivered. Receipt writes are intentionally per message/member.
class ReceiptService {
  ReceiptService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<void> markDelivered(String conversationId, String messageId) =>
      _mark(conversationId, messageId, 'delivered');

  Future<void> markRead(String conversationId, String messageId) =>
      _mark(conversationId, messageId, 'read');

  Future<void> _mark(String conversationId, String messageId, String state) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to update receipts.');
    final receipt = _db.collection('conversations').doc(conversationId)
        .collection('messages').doc(messageId).collection('receipts').doc(uid);
    await _db.runTransaction((tx) async {
      final existing = await tx.get(receipt);
      final current = existing.data()?['state'];
      if (current == 'read' || current == state) return;
      tx.set(receipt, {'uid': uid, 'state': state, 'updatedAt': FieldValue.serverTimestamp()});
    });
  }
}
