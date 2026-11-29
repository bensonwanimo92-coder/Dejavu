/// Durable outbound message record. Stored locally before network transmission.
/// Account-scoped to avoid leaking queued messages between signed-in users.
class OutboxItem {
  const OutboxItem({required this.id, required this.accountId, required this.conversationId,
    required this.body, required this.createdAtMs, this.attempts = 0,
    this.nextAttemptAtMs = 0, this.lastError});

  final String id;
  final String accountId;
  final String conversationId;
  final String body;
  final int createdAtMs;
  final int attempts;
  final int nextAttemptAtMs;
  final String? lastError;

  Map<String, Object?> toMap() => {
    'id': id, 'account_id': accountId, 'conversation_id': conversationId,
    'body': body, 'created_at_ms': createdAtMs, 'attempts': attempts,
    'next_attempt_at_ms': nextAttemptAtMs, 'last_error': lastError,
  };

  factory OutboxItem.fromMap(Map<String, Object?> map) => OutboxItem(
    id: map['id'] as String, accountId: map['account_id'] as String,
    conversationId: map['conversation_id'] as String, body: map['body'] as String,
    createdAtMs: map['created_at_ms'] as int, attempts: map['attempts'] as int? ?? 0,
    nextAttemptAtMs: map['next_attempt_at_ms'] as int? ?? 0,
    lastError: map['last_error'] as String?,
  );
}
