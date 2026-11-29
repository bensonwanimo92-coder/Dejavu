import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'media_upload_service.dart';

/// Publishes uploaded media metadata and the conversation preview atomically.
/// Membership is rechecked at publish time to avoid writing into stale chats.
class MediaMessageService {
  MediaMessageService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<String> publish({required String conversationId, required MediaUploadResult media,
      String? caption}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to send media.');
    if (conversationId.isEmpty) throw ArgumentError('Conversation is required.');
    final doc = _db.collection('conversations').doc(conversationId).collection('messages').doc();
    final conversation = _db.collection('conversations').doc(conversationId);
    await _db.runTransaction((tx) async {
      final chat = await tx.get(conversation);
      final members = (chat.data()?['members'] as List<dynamic>?) ?? const [];
      if (!chat.exists || !members.contains(uid)) throw StateError('Conversation access denied.');
      tx.set(doc, {
      'id': doc.id, 'senderId': uid, 'kind': 'media',
      'mediaId': media.id, 'mediaUrl': media.url, 'mediaType': media.contentType,
      'mediaBytes': media.bytes, 'caption': (caption ?? '').trim(),
      'createdAt': FieldValue.serverTimestamp(), 'editedAt': null,
      'deleted': false, 'deliveryState': 'pending',
      });
      tx.set(conversation, {
        'lastMessage': (caption ?? '').trim().isNotEmpty ? (caption ?? '').trim() : '[Media]',
        'lastSenderId': uid, 'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    return doc.id;
  }
}
