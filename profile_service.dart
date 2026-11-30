import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/profile.dart';

/// Account-profile operations. First-time username reservation is atomic in Firestore.
class ProfileService {
  ProfileService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? (throw StateError('Sign in first'));

  Future<void> saveProfile({required String displayName, String? bio, String? photoUrl}) async {
    final name = displayName.trim();
    if (!DeJavuProfile.validDisplayName(name)) throw ArgumentError('Display name is invalid');
    final bioText = (bio ?? '').trim();
    if (bioText.length > 160) throw ArgumentError('Bio is too long');
    final uid = _uid;
    final payload = {'displayName': name, 'bio': bioText, if (photoUrl != null) 'photoUrl': photoUrl};
    await _db.collection('users').doc(uid).set(payload, SetOptions(merge: true));
    final existing = await getMyProfile();
    await _db.collection('publicProfiles').doc(uid).set({
      'uid': uid, 'username': existing?['username'] ?? '',
      'displayName': name, 'bio': bioText, 'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
  Future<bool> isUsernameAvailable(String username) async {
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) return false;
    if (RegExp(r'^(admin|support|system|dejavu|de_javu)
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) throw ArgumentError('Invalid username');
    if (RegExp(r'^(admin|support|system|dejavu|de_javu)$').hasMatch(normalized)) throw ArgumentError('This username is reserved.');
    final uid = _uid, nameRef = _db.collection('usernames').doc(normalized), userRef = _db.collection('users').doc(uid), publicRef = _db.collection('publicProfiles').doc(uid);
    await _db.runTransaction((tx) async {
      final nameSnap = await tx.get(nameRef), userSnap = await tx.get(userRef);
      if (nameSnap.exists && nameSnap.data()?['uid'] != uid) throw StateError('Username is already taken.');
      final previous = userSnap.data()?['username'];
      if (previous is String && previous.isNotEmpty && previous != normalized) throw StateError('Username changes are not yet supported.');
      if (!nameSnap.exists) tx.set(nameRef, {'uid': uid, 'username': normalized, 'createdAt': FieldValue.serverTimestamp()});
      tx.set(userRef, {'username': normalized, 'usernameUpdatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      final userData = userSnap.data() ?? {};
      tx.set(publicRef, {'uid': uid, 'username': normalized, 'displayName': userData['displayName'] ?? '', 'bio': userData['bio'] ?? '', 'photoUrl': userData['photoUrl'], 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    });
    return normalized;
  }
  Future<Map<String, dynamic>> lookupUsername(String username) async {
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) throw ArgumentError('Invalid username');
    final snap = await _db.collection('usernames').doc(normalized).get();
    if (!snap.exists) return {'found': false};
    return {'found': true, 'uid': snap.data()?['uid'], 'username': normalized};
  }
  Future<Map<String, dynamic>?> getMyProfile() async { return (await _db.collection('users').doc(_uid).get()).data(); }
}
).hasMatch(normalized)) return false;
    final snap = await _db.collection('usernames').doc(normalized).get();
    return !snap.exists || snap.data()?['uid'] == _uid;
  }

  Future<String> reserveUsername(String username) async {
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) throw ArgumentError('Invalid username');
    if (RegExp(r'^(admin|support|system|dejavu|de_javu)$').hasMatch(normalized)) throw ArgumentError('This username is reserved.');
    final uid = _uid, nameRef = _db.collection('usernames').doc(normalized), userRef = _db.collection('users').doc(uid), publicRef = _db.collection('publicProfiles').doc(uid);
    await _db.runTransaction((tx) async {
      final nameSnap = await tx.get(nameRef), userSnap = await tx.get(userRef);
      if (nameSnap.exists && nameSnap.data()?['uid'] != uid) throw StateError('Username is already taken.');
      final previous = userSnap.data()?['username'];
      if (previous is String && previous.isNotEmpty && previous != normalized) throw StateError('Username changes are not yet supported.');
      if (!nameSnap.exists) tx.set(nameRef, {'uid': uid, 'username': normalized, 'createdAt': FieldValue.serverTimestamp()});
      tx.set(userRef, {'username': normalized, 'usernameUpdatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      final userData = userSnap.data() ?? {};
      tx.set(publicRef, {'uid': uid, 'username': normalized, 'displayName': userData['displayName'] ?? '', 'bio': userData['bio'] ?? '', 'photoUrl': userData['photoUrl'], 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    });
    return normalized;
  }
  Future<Map<String, dynamic>> lookupUsername(String username) async {
    final normalized = DeJavuProfile.normalizeUsername(username);
    if (!DeJavuProfile.validUsername(normalized)) throw ArgumentError('Invalid username');
    final snap = await _db.collection('usernames').doc(normalized).get();
    if (!snap.exists) return {'found': false};
    return {'found': true, 'uid': snap.data()?['uid'], 'username': normalized};
  }
  Future<Map<String, dynamic>?> getMyProfile() async { return (await _db.collection('users').doc(_uid).get()).data(); }
}
