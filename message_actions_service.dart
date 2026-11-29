import 'package:cloud_functions/cloud_functions.dart';

/// Server-enforced message edit and soft-delete actions.
class MessageActionsService {
  MessageActionsService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  Future<void> edit({required String conversationId, required String messageId, required String text}) async {
    final value = text.trim();
    if (conversationId.isEmpty || messageId.isEmpty || value.isEmpty || value.length > 4000) {
      throw ArgumentError('Invalid message edit.');
    }
    await _functions.httpsCallable('editMessage').call({
      'conversationId': conversationId, 'messageId': messageId, 'text': value,
    });
  }

  Future<void> delete({required String conversationId, required String messageId}) async {
    if (conversationId.isEmpty || messageId.isEmpty) throw ArgumentError('Invalid message identifiers.');
    await _functions.httpsCallable('deleteMessage').call({
      'conversationId': conversationId, 'messageId': messageId,
    });
  }
}
