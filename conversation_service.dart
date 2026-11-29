import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Direct-chat creation service. This is a client scaffold; authoritative rules
/// and server-side username resolution/limits are still required before release.
class ConversationService {
  ConversationService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  String directId(String firstUid, String secondUid) {
    if (firstUid == secondUid) throw ArgumentError('Cannot chat with yourself');
    final ids = [firstUid, secondUid]..sort();
    return ids.join('_');
  }

  Future<String> openDirect(String otherUid, {String? otherDisplayName}) async {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) throw StateError('Sign in required');
    if (otherUid == me) throw ArgumentError('Cannot chat with yourself');
    final ids = [me, otherUid]..sort();
    final id = directId(me, otherUid);
    final conversation = _db.collection('conversations').doc(id);
    await _db.runTransaction((tx) async {
      final existing = await tx.get(conversation);
      if (existing.exists) {
        final members = List<String>.from(existing.data()?['members'] ?? const []);
        if (members.length != 2 || !members.contains(me) || !members.contains(otherUid)) {
          throw StateError('Invalid direct conversation membership');
        }
      } else {
        tx.set(conversation, {'members': ids, 'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(), 'type': 'direct'});
      }
    });
    final label = (otherDisplayName ?? 'Chat').trim();
    // Clients may write only their own private chat index. Never write another
    // user's private index from this device (Firestore rules prohibit it).
    await _db.collection('users').doc(me).collection('chats').doc(id).set({
      'title': label,
      'conversationId': id,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return id;
  }
}
