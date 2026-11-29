import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// Contact book management. Mutations are callable-backed so the server can
/// enforce blocking, reciprocal contact indexes and identity consistency.
class ContactBookService {
  ContactBookService({FirebaseFunctions? functions, FirebaseFirestore? firestore})
      : _functions = functions ?? FirebaseFunctions.instance,
        _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFunctions _functions;
  final FirebaseFirestore _db;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Stream<QuerySnapshot<Map<String, dynamic>>> watchContacts() =>
      _db.collection('users').doc(_uid).collection('contacts')
          .orderBy('addedAt', descending: true).snapshots();

  Future<void> removeContact(String contactUid) async {
    if (contactUid.trim().isEmpty || contactUid == _uid) throw ArgumentError('Invalid contact');
    await _functions.httpsCallable('removeContact').call({'contactUid': contactUid});
  }

  Future<void> renameContactLocally(String contactUid, String displayName) async {
    final name = displayName.trim();
    if (contactUid.isEmpty || contactUid == _uid || name.length > 80) throw ArgumentError('Invalid contact name');
    // Local alias is scoped to the owner's contact record, never the public profile.
    await _db.collection('users').doc(_uid).collection('contacts').doc(contactUid)
        .set({'localAlias': name, 'aliasUpdatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }
}
