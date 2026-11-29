# Chat action UI integration

The chat screen now exposes a long-press action sheet for reply, reaction, edit/delete of sender-owned messages, pin/unpin, copy, and report of messages from other participants.

## Release blockers
- Implement and verify the callable endpoints (`replyToMessage`, `setMessagePinned`, `toggleReaction`, `editMessage`, `deleteMessage`) and their authorization checks.
- Verify reporting rules and abuse-report access controls; the client report service is not proof of safe report storage.
- Define canonical reply metadata and render it from server-written message records; the current client display is conditional on `replyToText`.
- Confirm deleted-message behavior, pin permissions, reaction idempotency, edit window and evidence retention.
- Compile, test on Firebase emulators and exercise concurrency/offline failure cases before release.
