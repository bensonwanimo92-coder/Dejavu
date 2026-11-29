# Group lifecycle

## Current source scaffolding
- Group creation is callable-backed and validates title, description and membership size.
- Owner-only add and remove member callables synchronize the conversation, group document and member chat indexes.
- Non-owner participants can leave and their index is removed.
- Owners are required to transfer ownership before leaving; ownership transfer is not yet implemented.
- Group reactions use a server callable and one reaction document per member/message.

## Still required before release
- Admin roles and ownership transfer; remove/add permissions configurable by role.
- Invitation links with expiry, revocation and abuse controls.
- Member history visibility, join/leave system events, group mute and report controls.
- Rate limiting and App Check enforcement.
- Emulator/security tests and concurrency review.

## Caution
Callables currently have App Check enforcement disabled. This is development scaffolding and must be hardened before public release.
