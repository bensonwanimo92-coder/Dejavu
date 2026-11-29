import 'package:cloud_functions/cloud_functions.dart';

/// Reactions are toggled through a trusted backend callable.
class ReactionService {
  ReactionService({FirebaseFunctions? functions}) : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  Future<void> toggle({required String conversationId, required String messageId, required String emoji}) async {
    if (conversationId.isEmpty || messageId.isEmpty || emoji.trim().isEmpty || emoji.length > 16) {
      throw ArgumentError('Invalid reaction request.');
    }
    await _functions.httpsCallable('toggleReaction').call({
      'conversationId': conversationId, 'messageId': messageId, 'emoji': emoji,
    });
  }
}
