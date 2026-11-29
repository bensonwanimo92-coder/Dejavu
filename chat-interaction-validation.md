# Chat interaction validation (Milestone 2.5)

## Implemented callable contracts
- `replyToMessage`: authenticates caller, verifies conversation membership and source message existence/non-deletion, then creates a reply message with truncated reference metadata.
- `setMessagePinned`: authenticates and verifies membership; group pin changes are restricted to the group owner in this scaffold.
- `submitMessageReport`: validates reason and details, verifies caller and reported target membership, and verifies reported message sender matches target when message ID supplied.
- Report client uses the callable instead of direct report collection writes.

## Release gates / risks
- Enable and enforce Firebase App Check on callable endpoints after platform setup and testing.
- Add rate limits, abuse controls and moderation queues to report intake; callable currently has no per-user quota.
- Review whether group pin permissions should be owner-only, admin role or member pinning, and implement explicit roles.
- Check Firestore/Storage rules for report collection, message writes and media; Functions Admin SDK bypasses rules.
- Verify reply metadata display, edited/deleted message behavior, idempotency and concurrent pin/reaction operations.
- Run emulator tests and TypeScript/Flutter builds before deployment; these were not run in this workspace.
