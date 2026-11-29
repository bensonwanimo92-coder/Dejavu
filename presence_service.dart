import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Best-effort presence heartbeat. For reliable disconnect detection, a future
/// RTDB-backed coordinator/Cloud Function is recommended; Firestore alone cannot
/// guarantee an immediate offline transition when a device loses connectivity.
class PresenceService {
  PresenceService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<void> updatePresence({required bool online}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to update presence.');
    await _db.collection('users').doc(uid).collection('private').doc('presence').set({
      'uid': uid,
      'state': online ? 'online' : 'offline',
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setOffline() => updatePresence(online: false);
  Future<void> setOnline() => updatePresence(online: true);
}
