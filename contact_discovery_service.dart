import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Username search and contact update inbox. Search is server-mediated and
/// returns only the minimum public identity fields, not private profile data.
class ContactDiscoveryService {
  ContactDiscoveryService({FirebaseFunctions? functions, FirebaseFirestore? firestore})
      : _functions = functions ?? FirebaseFunctions.instance,
        _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFunctions _functions;
  final FirebaseFirestore _db;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<Map<String, dynamic>> searchUsername(String username) async {
    final normalized = username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(normalized)) throw ArgumentError('Invalid username');
    final result = await _functions.httpsCallable('lookupUsername').call({'username': normalized});
    return Map<String, dynamic>.from(result.data as Map);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> usernameChangeInbox() =>
      _db.collection('users').doc(_uid).collection('contacts').snapshots();

  Future<void> acknowledgeChange(String contactUid, String changeId) async {
    await _functions.httpsCallable('acknowledgeUsernameChangeEvent').call({'contactUid': contactUid, 'changeId': changeId});
  }
}
