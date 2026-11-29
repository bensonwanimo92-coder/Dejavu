import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/privacy_settings.dart';

/// Persists account privacy preferences separately from the public/profile payload.
class PrivacySettingsService {
  PrivacySettingsService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> _ref() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to manage privacy settings.');
    return _db.collection('users').doc(uid).collection('private').doc('settings');
  }

  Future<DeJavuPrivacySettings> load() async {
    final snap = await _ref().get();
    if (!snap.exists) return const DeJavuPrivacySettings();
    return DeJavuPrivacySettings.fromMap(snap.data() ?? const {});
  }

  Future<void> save(DeJavuPrivacySettings settings) => _ref().set({
    ...settings.toMap(), 'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}
