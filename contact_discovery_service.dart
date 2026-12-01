import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// Username discovery and contact addition.
class ContactDiscoveryService {
  ContactDiscoveryService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ??
      (throw StateError('Sign in first'));

  Future<Map<String, dynamic>> searchUsername(String username) async {
    final normalized =
        username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,24}

  Future<void> addByUsername(String username) async {
    final result = await searchUsername(username);
    if (result['found'] != true || result['uid'] is! String) {
      throw StateError('Username not found.');
    }
    final targetUid = result['uid'] as String;
    if (targetUid == _uid) throw StateError('You cannot add yourself.');
    await FirebaseFunctions.instance
        .httpsCallable('addContactByUid')
        .call({'contactUid': targetUid});
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> usernameChangeInbox() =>
      _db.collection('users').doc(_uid).collection('contacts').snapshots();

  /// Acknowledgement is not supported by the currently deployed backend.
  Future<void> acknowledgeChange(String contactUid, String changeId) async {
    throw StateError(
      'Username-change acknowledgement requires a backend endpoint.',
    );
  }
}
).hasMatch(normalized)) {
      throw ArgumentError('Invalid username');
    }
    // Resolve the username through the authenticated callable rather than a
    // direct client read of the usernames index (which depends on Firestore rules).
    final result = await FirebaseFunctions.instance
        .httpsCallable('lookupUsername')
        .call({'username': normalized});
    final data = Map<String, dynamic>.from(result.data as Map);
    if (data['found'] != true || data['uid'] is! String) {
      return {'found': false};
    }
    return {'found': true, 'uid': data['uid'], 'username': normalized};
  }

  Future<void> addByUsername(String username) async {
    final result = await searchUsername(username);
    if (result['found'] != true || result['uid'] is! String) {
      throw StateError('Username not found.');
    }
    final targetUid = result['uid'] as String;
    if (targetUid == _uid) throw StateError('You cannot add yourself.');
    await FirebaseFunctions.instance
        .httpsCallable('addContactByUid')
        .call({'contactUid': targetUid});
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> usernameChangeInbox() =>
      _db.collection('users').doc(_uid).collection('contacts').snapshots();

  /// Acknowledgement is not supported by the currently deployed backend.
  Future<void> acknowledgeChange(String contactUid, String changeId) async {
    throw StateError(
      'Username-change acknowledgement requires a backend endpoint.',
    );
  }
}
