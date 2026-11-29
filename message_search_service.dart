import 'package:cloud_firestore/cloud_firestore.dart';

/// Search helper based on an explicitly maintained token field. This is not a
/// full-text engine; indexing and authorization must be handled by trusted backend.
class MessageSearchService {
  MessageSearchService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  static List<String> tokensForIndex(String text) {
    final normalized = text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_ ]'), ' ');
    return normalized.split(RegExp(r'\s+')).where((t) => t.length >= 2).toSet().take(30).toList();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> searchConversation({
    required String conversationId, required String token,
  }) async {
    final normalized = token.trim().toLowerCase();
    if (normalized.length < 2 || normalized.length > 32) return [];
    final result = await _db.collection('conversations').doc(conversationId)
        .collection('messages').where('searchTokens', arrayContains: normalized)
        .orderBy('createdAt', descending: true).limit(30).get();
    return result.docs;
  }
}
