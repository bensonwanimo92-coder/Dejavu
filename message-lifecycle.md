# Message lifecycle and reliability design

## Lifecycle

`queued -> sending -> sent -> delivered -> read`; transient failures transition to `failed` and can be retried. Client state is not authoritative: the server timestamp and recipient/device acknowledgements are authoritative.

## Proposed message record

- immutable `messageId` generated on client before enqueueing
- conversation and sender IDs
- message kind and payload/caption
- created timestamp (client timestamp for display, server timestamp for ordering authority)
- reply target ID; edit/deletion metadata
- per-recipient delivery/read state kept separately for group conversations
- encryption metadata and ciphertext once E2EE is implemented; do not store plaintext previews for encrypted chats

## Sending algorithm

1. Persist message locally before showing it as queued.
2. Send with the stable ID; backend create is idempotent (duplicate IDs are ignored/reconciled).
3. On success, reconcile server timestamp and sent status.
4. Recipient device acknowledges delivery; read acknowledgement is sent only if user has receipts enabled.
5. Retry transient failures with exponential backoff and jitter, bounded retry count, and connectivity-aware scheduling. Keep user-visible retry action.
6. On sign-out, isolate local database by account and clear account-specific caches according to retention policy.

## Pagination

Use a Firestore cursor (`startAfterDocument`) and bounded page sizes, initially 30 messages. Fetch older pages only on demand. Avoid listeners on entire history; realtime listeners cover the newest bounded window.

## Pending decisions before production

- E2EE protocol/library and multi-device key lifecycle
- local database and encryption-at-rest approach
- media storage provider and retention policy
- push notification privacy defaults (generic text by default for encrypted chats)
- group receipt semantics and moderation controls

## Source milestone: SQLite outbox scaffold

The source now includes an account-scoped SQLite outbox (`sqflite`) with stable message IDs, queued-first persistence, due-item selection, bounded exponential retry/backoff, and an explicit Firestore sender that checks conversation membership and reuses the same message document ID on retries. The queue sender is a service scaffold: app-level connectivity scheduling, optimistic rendering, and rule-compatible conversation summary updates still need integration. Do not represent it as fully offline-ready until that integration and platform build are verified.

## Recipient receipts and bounded history (construction milestone)
- Receipts live under `messages/{messageId}/receipts/{recipientUid}` with a state of `delivered` or `read`.
- A read state is monotonic; it cannot be overwritten with delivered.
- Receipts are recipient-specific, so group conversations can aggregate delivery/read counts without writing a global message status.
- History fetches are cursor-based, newest-first, and bounded to 50 items per request.
- Receipt/history service source exists, but UI integration and security-rule emulator verification remain pending.

## Server message actions (construction scaffold)
- `editMessage` callable validates membership, author, non-deleted status, text size and a 15-minute edit window, then records `editedAt`.
- `deleteMessage` callable validates membership and author and soft-deletes the content (`text` cleared, `deletedAt` set) for the conversation.
- Client wrapper: `lib/services/message_actions_service.dart`.
- These callables require deployment and emulator/security review; callable App Check enforcement is not yet enabled.
- `forwardTextMessage` callable creates a new text message in a destination conversation and marks it forwarded; the original message ID/sender are not copied as identity. Media forwarding remains future work.
