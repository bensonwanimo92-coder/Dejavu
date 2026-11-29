import 'package:cloud_functions/cloud_functions.dart';

/// Thin client for message interactions. All authorization and mutations are
/// expected to be enforced by callable functions, not trusted to this client.
class ChatInteractionService {
  ChatInteractionService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  Future<void> reply({required String conversationId, required String messageId, required String text}) async {
    final body = text.trim();
    _validate(conversationId, messageId);
    if (body.isEmpty || body.length > 4000) throw ArgumentError('Reply text must be 1–4,000 characters.');
    await _functions.httpsCallable('replyToMessage').call({'conversationId': conversationId, 'messageId': messageId, 'text': body});
  }

  Future<void> pin({required String conversationId, required String messageId, required bool pinned}) async {
    _validate(conversationId, messageId);
    await _functions.httpsCallable('setMessagePinned').call({'conversationId': conversationId, 'messageId': messageId, 'pinned': pinned});
  }

  Future<void> toggleReaction({required String conversationId, required String messageId, required String emoji}) async {
    _validate(conversationId, messageId);
    if (emoji.isEmpty || emoji.runes.length > 8) throw ArgumentError('Invalid reaction.');
    await _functions.httpsCallable('toggleReaction').call({'conversationId': conversationId, 'messageId': messageId, 'emoji': emoji});
  }

  void _validate(String conversationId, String messageId) {
    if (conversationId.isEmpty || messageId.isEmpty) throw ArgumentError('Message identifiers are required.');
  }
}
