import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/profile.dart';

/// Account-profile operations. Username reservation/lookup use trusted callables;
/// profile data is stored in the signed-in user's private document.
class ProfileService {
  ProfileService({FirebaseFirestore? firestore, FirebaseFunctions? functions})
      : _db = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<void> saveProfile({required String displayName, String? bio, String? photoUrl}) async {
    final name = displayName.trim();
    if (!DeJavuProfile.validDisplayName(name)) throw ArgumentError('Display name is invalid');
    final bioText = (bio ?? '').trim();
    if (bioText.length > 160) throw ArgumentError('Bio is too long');
    await _db.collection('users').doc(_uid).set({
      'displayName': name,
      'bio': bioText,
      if (photoUrl != null) 'photoUrl': photoUrl,
    }, SetOptions(merge: true));
  }

  Future<String> reserveUsername(String username) async {
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) throw ArgumentError('Invalid username');
    final result = await _functions.httpsCallable('reserveUsername').call({'username': normalized});
    return (result.data as Map)['username'] as String;
  }

  Future<Map<String, dynamic>> lookupUsername(String username) async {
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) throw ArgumentError('Invalid username');
    final result = await _functions.httpsCallable('lookupUsername').call({'username': normalized});
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>?> getMyProfile() async {
    final snap = await _db.collection('users').doc(_uid).get();
    return snap.data();
  }
}
