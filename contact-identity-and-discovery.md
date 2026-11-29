# Contact identity and discovery

- A contact is anchored to immutable Firebase UID, not their mutable username.
- Username changes preserve the UID and produce a per-contact event containing old/new names.
- Former username aliases are reserved; policy and retention should be reviewed before release.
- Username search is rate-limited and App Check should be enforced; minimize returned fields.
- Quick Add uses opaque expiring tokens, intended to be encoded into QR codes. Camera permission, scanner UI, QR rendering and manual fallback are still pending.
- Username-change events require a callable acknowledgement endpoint and rules review before UI integration.
- Contact sync should never upload address-book contents without explicit consent. Optional address-book matching should hash/normalize locally and use privacy-preserving server matching, with deletion controls.
- Source/backend additions have not been compiled or emulator-tested.
