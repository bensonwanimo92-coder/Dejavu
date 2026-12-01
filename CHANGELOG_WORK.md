# Work log - 29 Nov 2026

- Added callable `removeContact`: authenticated, validates target, deletes only caller-owned contact and nested username-change alerts.
- Updated Firestore rules to allow contact-owner local alias changes only (`localAlias`, `aliasUpdatedAt`); server-controlled contact identity fields remain protected.
- Contact stream orders by `addedAt` rather than `displayName`, which is not guaranteed to exist on contact records.
- These changes have not yet been validated against a live Firebase deployment or Flutter compiler.

### Cloud CI hardening / outbox correction (Nov 29, 2026)
- Fixed a Flutter SQLite outbox retry-now call that omitted the `outbox` table argument to `Database.update`, a source-level compile blocker.
- Updated GitHub Actions to run strict Flutter analysis (no swallowed failures), compile the Firebase Functions TypeScript source, and then build the debug APK.
- The workflow still requires the source to be pushed to a GitHub repository before a cloud runner can execute.

- Static security/source review added explicit release blockers: callable App Check/rate-limits, direct-chat rule testing, group callable validation, username notification fan-out limits, quick-add abuse controls, media scanning/metadata integration, and an E2EE design. No runtime tests or compilation are claimed.

## Nov 29, 2026 — Direct-chat flow and private index permissions
- Replaced the chat-start dialog's prohibited public-user collection query with the callable username lookup, avoiding reliance on unrestricted user-profile reads.
- Routed conversation creation through ConversationService so direct chat documents carry the expected `type: direct` metadata and deterministic membership validation.
- Changed the conversation service to create/update only the signed-in user's private chat index; it no longer attempts client-side writes into the other participant's private index.
- These source changes still require Flutter analysis and Firebase emulator/CI tests; they are not presented as compiled or runtime-verified.

## 2026-11-29 — Outbox recovery integration
- Chat screen now attempts queued-message synchronization at startup, when connectivity returns, on app resume, and on a 30-second cadence.
- Synchronization is guarded against overlapping runs and uses the existing durable SQLite account-scoped queue and retry/backoff schedule.
- This is source integration only; runtime behavior still requires a Flutter build and device/emulator validation.

### Nov 29, 2026 — media message integration pass
- Firestore message creation rules now admit a constrained media-message schema in addition to text messages, with sender, type, URL, size, caption, timestamp, and initial-state checks.
- Media metadata publishing now verifies conversation membership in a transaction, writes the media message, and updates the conversation preview atomically.
- This remains unverified against the Firebase Rules Emulator/device; URLs are client-submitted metadata and need stronger server/storage-object validation before release.

## Security rules pass — account records and blocking (2026-11-29)
- Denied direct client writes to device registration and cryptographic key collections pending trusted protocol/backend publication.
- Constrained block-list creation to the owner, target UID, server timestamp, and optional note (max 120 chars); disallowed updates and self-blocking.
- Hardened block-note truncation in client service.
- Not emulator-verified; rules need Firebase Emulator tests and service-flow validation.


## 2026-11-30 — Integrated chat, Moments and visual pass
- Chat bubbles now render message timestamps and live receipt-state indicators from per-message receipt documents.
- Moments composition now offers camera/gallery photo and video capture, optional captions, 30 MB guard, and upload progress feedback before publishing the 24-hour record.
- App theme seed, app bars and input surfaces aligned to De~javu navy/cyan/purple direction.
- Firebase rules profile-field allowlist corrected for profile-editor timestamp writes; unrestricted Moment updates disabled until safe field-level rules exist.
- These changes are source-level until the latest CI run and user-device/Firebase verification complete. Calling, voice notes, Moments audience enforcement, translation engine and callable-backed features remain open work.


## 2026-11-30 — Voice-note integration
- Added in-chat AAC recording with recording timer, stop-and-send, Storage upload progress and Firestore media-message publication.
- Added microphone permission to the generated Android manifest and audio playback controls to voice-note bubbles.
- This is source-level implementation pending the latest CI build and real Android permission/audio playback verification.


## 2026-11-30 — Spark-compatible messaging and rules alignment
- Replaced callable-backed core reply, reaction, pin, edit and delete client operations with Firestore-native transactions/writes and constrained rules, avoiding callable Cloud Functions for those chat actions on the Spark plan.
- Added per-user reaction documents and aggregate reaction display.
- Corrected Storage rules line endings; constrained owner translation preference data in Firestore rules.
- Remaining blockers are explicit: call transport/TURN, translation engine provider, Moments audience enforcement, callable-backed group/contact workflows and rule-emulator/device verification.


## 2026-11-30 — Username, media backend and calls
- Added live username availability to onboarding and exposed the username on profile editor; direct chat username lookup already uses the reserved mapping.
- Added authenticated Cloudflare R2 Worker and Flutter uploader for profile photos and photo/video Moments, removing their dependency on Firebase Storage's Spark-inaccessible buckets.
- Added WebRTC audio/video peer connection screens, Firestore call signaling and participant-scoped call rules. Optional TURN credentials are generated server-side by the Worker and remain disabled until paid relay credentials are approved.
- CI found a malformed username-service insertion and lint issues; rewrote ProfileService and corrected analyzer findings. Latest branch build still pending.
- Explicit remaining boundary: chat attachments and voice notes still use Firebase Storage; R2 deployment, TURN approval/configuration, Firebase rules deployment and two-device validation remain outstanding.
