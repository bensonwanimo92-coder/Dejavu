import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Contact records and username acknowledgement stored directly in Firestore.
class UsernameChangeService {
  UsernameChangeService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<void> addContact(String contactUid) async {
    if (contactUid == _uid || contactUid.isEmpty) throw ArgumentError('Invalid contact');
    final profile = await _db.collection('publicProfiles').doc(contactUid).get();
    if (!profile.exists) throw StateError('Profile not found');
    final username = profile.data()?['username'] as String? ?? '';
    final contactRef = _db.collection('users').doc(_uid).collection('contacts').doc(contactUid);
    final contactSnap = await contactRef.get();
    if (contactSnap.exists) {
      // Existing contact updates are restricted by Firestore rules to username metadata.
      await contactRef.update({'lastKnownUsername': username});
    } else {
      // New contact creation uses the exact permitted creation schema.
      await contactRef.set({
        'uid': contactUid,
        'lastKnownUsername': username,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
  }
  Stream<QuerySnapshot<Map<String, dynamic>>> contactChanges() => _db.collection('users').doc(_uid).collection('contacts').snapshots();
  Future<Map<String, dynamic>?> currentProfile(String uid) async => (await _db.collection('publicProfiles').doc(uid).get()).data();
  Future<void> acknowledgeUsername(String contactUid, String username) async {
    final normalized = username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    if (contactUid == _uid || normalized.isEmpty) throw ArgumentError('Invalid contact or username');
    await _db.collection('users').doc(_uid).collection('contacts').doc(contactUid).update({
      'lastKnownUsername': normalized, 'usernameAcknowledgedAt': FieldValue.serverTimestamp(),
    });
  }
}
