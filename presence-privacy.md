# Presence and privacy settings groundwork

- `PresenceService` writes a private per-user online/offline state and timestamp.
- `PrivacySettingsService` persists last-seen visibility, read receipts, typing indicators, Moments audience and group-invite preferences.
- Preferences and presence live under `users/{uid}/private/{settings|presence}` and are owner-readable/writable under Firestore rules.
- This storage layout is private by default. A later mediated presence service must selectively expose presence based on contacts, block status and settings; do not make private documents readable to all chat members.
- Firestore-only presence is best-effort and cannot reliably detect sudden disconnects. A realtime backend/Cloud Function coordinator should be used before promising accurate presence.
- Settings are not yet wired into UI or all messaging/receipt flows. In particular, read-receipt and typing preference enforcement still needs integration and verification.
