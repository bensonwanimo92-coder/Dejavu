import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// Watches followed/contact profile documents for username changes. A username
/// change should never silently replace the identity a user recognizes.
class UsernameChangeService {
  UsernameChangeService({FirebaseFirestore? firestore, FirebaseFunctions? functions})
      : _db = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<void> addContact(String contactUid) async {
    if (contactUid == _uid || contactUid.isEmpty) throw ArgumentError('Invalid contact');
    final profile = await _db.collection('users').doc(contactUid).get();
    if (!profile.exists) throw StateError('Profile not found');
    await _functions.httpsCallable('addContactByUid').call({'contactUid': contactUid});
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> contactChanges() =>
      _db.collection('users').doc(_uid).collection('contacts').snapshots();

  /// Contact records are expected to hold the last acknowledged username.
  /// The UI can compare it with the current profile's username and show a
  /// change notice rather than silently updating the display.
  Future<Map<String, dynamic>?> currentProfile(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    return snap.data();
  }

  Future<void> acknowledgeUsername(String contactUid, String username) async {
    await _functions.httpsCallable('acknowledgeContactUsername').call({
      'contactUid': contactUid, 'username': username.trim().toLowerCase(),
    });
  }
}
