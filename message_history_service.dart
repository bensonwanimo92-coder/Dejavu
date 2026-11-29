import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Cursor-based history fetcher to keep chat opening and scrollback bounded.
class MessageHistoryService {
  MessageHistoryService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> latest(String chatId,
      {int limit = 30}) async {
    _requireUser();
    final snap = await _db.collection('conversations').doc(chatId)
        .collection('messages').orderBy('createdAt', descending: true)
        .limit(limit.clamp(1, 50)).get();
    return snap.docs;
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> older(String chatId,
      {required DocumentSnapshot<Map<String, dynamic>> cursor, int limit = 30}) async {
    _requireUser();
    final snap = await _db.collection('conversations').doc(chatId)
        .collection('messages').orderBy('createdAt', descending: true)
        .startAfterDocument(cursor).limit(limit.clamp(1, 50)).get();
    return snap.docs;
  }

  void _requireUser() {
    if (_auth.currentUser == null) throw StateError('Sign in to view messages.');
  }
}
