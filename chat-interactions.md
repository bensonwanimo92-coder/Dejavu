# Chat interactions and message action policy

## Client service
`ChatInteractionService` is a thin callable-function client for reply, pin/unpin and reactions. The client is not authoritative: every function must authenticate the caller, verify conversation membership and message existence, enforce block state and limits, and use atomic writes where possible.

## Backend contract (release gate)
- `replyToMessage`: create a reply with a server-validated parent message reference; reject cross-conversation references.
- `setMessagePinned`: enforce member permissions and pin limits; record actor and timestamp; support unpin.
- `toggleReaction`: validate emoji, deduplicate per-user reaction and apply rate limits.
- All callables must be idempotent where practical and return structured errors.
- Prevent mutation of deleted/expired messages and verify edit/delete time policy.

## UI integration
Chat screen should expose a long-press action sheet with Reply, React, Forward, Edit (own messages only), Delete (own messages only, server policy), Pin/Unpin, Copy (text only), and Report (incoming messages). Actions should be hidden or disabled based on message ownership and state, but backend authorization remains decisive.

## Security and usability
- Avoid loading full conversation histories; paginate and retain bounded query windows.
- Reply previews should reveal no more than a short text snippet or media label.
- Delete/forward/report actions need confirmation or feedback as appropriate.
- E2EE message search, reactions, and moderation must be designed without server-side plaintext message content.
