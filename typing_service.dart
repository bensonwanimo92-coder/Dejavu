import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Privacy-conscious typing signal. It stores only a short expiry and user ID,
/// not the text being typed. Clients should refresh expiry and clear on blur.
class TypingService {
  TypingService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<void> setTyping(String conversationId, bool typing) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final ref = _db.collection('conversations').doc(conversationId)
        .collection('typing').doc(uid);
    if (!typing) {
      await ref.delete();
      return;
    }
    await ref.set({'uid': uid, 'expiresAt': Timestamp.fromDate(
      DateTime.now().add(const Duration(seconds: 12))),
    });
  }
}
