import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';\nimport 'package:cloud_functions/cloud_functions.dart';

/// Username discovery uses Firestore directly, avoiding a Cloud Function.
/// Username reservation remains transactional in ProfileService.
class ContactDiscoveryService {
  ContactDiscoveryService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ??
      (throw StateError('Sign in first'));

  Future<Map<String, dynamic>> searchUsername(String username) async {
    final normalized = username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(normalized)) {
      throw ArgumentError('Invalid username');
    }
    final snap = await _db.collection('usernames').doc(normalized).get();
    if (!snap.exists || snap.data()?['uid'] is! String) return {'found': false};
    return {'found': true, 'uid': snap.data()!['uid'], 'username': normalized};
  }

  Future<void> addByUsername(String username) async {\n    final result = await searchUsername(username);\n    if (result['found'] != true || result['uid'] is! String) throw StateError('Username not found.');\n    final targetUid = result['uid'] as String;\n    if (targetUid == _uid) throw StateError('You cannot add yourself.');\n    await FirebaseFunctions.instance.httpsCallable('addContactByUid').call({'contactUid': targetUid});\n  }\n\n  Stream<QuerySnapshot<Map<String, dynamic>>> usernameChangeInbox() =>
      _db.collection('users').doc(_uid).collection('contacts').snapshots();

  /// Spark-only deployments currently have no server-side acknowledgement
  /// endpoint. Keep this explicit rather than silently reporting success.
  Future<void> acknowledgeChange(String contactUid, String changeId) async {
    throw StateError('Username-change acknowledgement requires a backend endpoint and is not available on the Spark-only client.');
  }
}
