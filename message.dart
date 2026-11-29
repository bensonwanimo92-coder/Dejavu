/// Domain model for De~javu messages. Firestore adapters are intentionally
/// isolated so the model can also be used by the local queue and tests.
enum MessageKind { text, image, video, audio, file, location, system }
enum MessageDelivery { queued, sending, sent, delivered, read, failed }

class DeJavuMessage {
  const DeJavuMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.kind,
    required this.createdAt,
    this.text = '',
    this.mediaPath,
    this.mediaMime,
    this.replyToId,
    this.editedAt,
    this.deletedAt,
    this.delivery = MessageDelivery.queued,
  });

  final String id, conversationId, senderId;
  final MessageKind kind;
  final DateTime createdAt;
  final String text;
  final String? mediaPath, mediaMime, replyToId;
  final DateTime? editedAt, deletedAt;
  final MessageDelivery delivery;

  bool get hasPayload => text.trim().isNotEmpty || mediaPath != null;
  bool get isDeleted => deletedAt != null;

  Map<String, Object?> toMap() => {
    'id': id, 'conversationId': conversationId, 'senderId': senderId,
    'kind': kind.name, 'createdAt': createdAt.toUtc().toIso8601String(),
    'text': text, 'mediaPath': mediaPath, 'mediaMime': mediaMime,
    'replyToId': replyToId, 'editedAt': editedAt?.toUtc().toIso8601String(),
    'deletedAt': deletedAt?.toUtc().toIso8601String(), 'delivery': delivery.name,
  };

  static DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
  static T _enumByName<T extends Enum>(Iterable<T> values, String? name, T fallback) {
    for (final value in values) { if (value.name == name) return value; }
    return fallback;
  }

  factory DeJavuMessage.fromMap(Map<String, Object?> m) => DeJavuMessage(
    id: m['id'] as String? ?? '', conversationId: m['conversationId'] as String? ?? '',
    senderId: m['senderId'] as String? ?? '', kind: _enumByName(MessageKind.values, m['kind'] as String?, MessageKind.text),
    createdAt: _date(m['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    text: m['text'] as String? ?? '', mediaPath: m['mediaPath'] as String?,
    mediaMime: m['mediaMime'] as String?, replyToId: m['replyToId'] as String?,
    editedAt: _date(m['editedAt']), deletedAt: _date(m['deletedAt']),
    delivery: _enumByName(MessageDelivery.values, m['delivery'] as String?, MessageDelivery.queued),
  );
}
