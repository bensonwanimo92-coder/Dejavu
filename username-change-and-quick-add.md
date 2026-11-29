# Username change detection and Quick Add

## Contact identity and username-change alerts
- Contacts are UID-based identities, not username-based. Changing a username does not change a contact's UID or break conversations.
- Each contact record stores the username last acknowledged by the owner. Compare that snapshot to the current profile username and show an explicit change notice (old/new username and acknowledgement action).
- Preserve the previous username as a historical alias in the trusted backend when username-change support is implemented; never silently recycle aliases in a way that permits impersonation. A username-change event should be surfaced to contacts and optionally in conversation banners.
- The current source contains a contact-snapshot service and acknowledgement callable, but the complete username-change transaction, alert UI and username history migration are still pending.

## Quick Add via QR
- The inviter creates an opaque, 256-bit random token with a 1–30 minute expiry; the QR encodes only the token.
- The server consumes the token transactionally and adds both users to each other's contacts, after checking blocks and profiles. Single-use tokens are retained as consumed records to prevent replay.
- The current source has token creation and redemption callable scaffolds and client services. Camera scanner UI, QR renderer, integration and deployment remain pending.
- QR invites should be presented as optional. No phone number is required.

## Privacy/security release gates
- Enable Firebase App Check and rate-limit invitation creation, redemption and contact additions.
- Rules must permit only owner reads of contact records; writes remain server-only.
- Avoid storing contact-book data or uploading phone numbers. QR token is temporary, opaque and single-use.
- Review invite retention, abuse reporting and blocking before release. These source changes are not yet compiled or emulator-tested.
