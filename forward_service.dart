import 'package:cloud_functions/cloud_functions.dart';

/// Forward text-only messages. Media forwarding will use a separate audited path.
class ForwardService {
  ForwardService({FirebaseFunctions? functions}) : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  Future<String> forward({required String sourceConversationId, required String sourceMessageId, required String targetConversationId}) async {
    if (sourceConversationId.isEmpty || sourceMessageId.isEmpty || targetConversationId.isEmpty || sourceConversationId == targetConversationId) {
      throw ArgumentError('Invalid forwarding request.');
    }
    final result = await _functions.httpsCallable('forwardTextMessage').call({
      'sourceConversationId': sourceConversationId,
      'sourceMessageId': sourceMessageId,
      'targetConversationId': targetConversationId,
    });
    final data = result.data;
    if (data is Map && data['messageId'] is String) return data['messageId'] as String;
    throw StateError('Forwarding response was incomplete.');
  }
}
