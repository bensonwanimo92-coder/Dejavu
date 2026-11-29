import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Block-list primitives. Messaging authorization must also enforce blocks server-side.
class BlockService {
  BlockService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<void> block(String otherUid, {String? note}) async {
    if (otherUid == _uid || otherUid.trim().isEmpty) throw ArgumentError('Invalid user');
    await _db.collection('users').doc(_uid).collection('blocks').doc(otherUid).set({
      'uid': otherUid,
      'createdAt': FieldValue.serverTimestamp(),
      if (note != null && note.trim().isNotEmpty) 'note': note.trim().length > 120 ? note.trim().substring(0, 120) : note.trim(),
    });
  }

  Future<void> unblock(String otherUid) async {
    await _db.collection('users').doc(_uid).collection('blocks').doc(otherUid).delete();
  }

  Stream<List<String>> blockedUsers() => _db.collection('users').doc(_uid)
      .collection('blocks').snapshots().map((snapshot) => snapshot.docs.map((d) => d.id).toList());

  Future<bool> isBlocked(String otherUid) async =>
      (await _db.collection('users').doc(_uid).collection('blocks').doc(otherUid).get()).exists;
}
