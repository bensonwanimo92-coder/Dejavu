# De~javu (early development source)

Flutter Android-first messaging foundation. Not production-ready and not yet compiled.

## Included
- Firebase initialization and auth gate
- Email/password sign-in, account creation, password reset
- Navigation shell for Chats, Moments, Calls, Settings
- Username lookup and direct-chat creation (early, not yet secure/private enough for production)
- Firestore-stream chat screen and text sending
- Starter Firestore rules

## Required setup
1. Install Flutter SDK and Android toolchain.
2. Register Android package `com.dejavu.chat` in Firebase.
3. Place the downloaded `google-services.json` in `android/app/`.
4. Ensure Google Services Gradle plugin is configured in Android Gradle files (FlutterFire/Flutter project standard setup).
5. Enable Email/Password Authentication in Firebase Console.
6. Create Firestore database, review and deploy `firebase/firestore.rules` using Firebase CLI.
7. Create profile documents in `users/{uid}` with `username` (lowercase) and `displayName` for lookup; current registration UI does not yet create them.
8. Run `flutter pub get`, then `flutter run`.

## Safety / gaps
- The included rules are a development starting point, not a production security audit.
- User discovery currently queries the public `users` collection and the rule allows signed-in reads. Do not use this in production; implement callable search with rate limits or an appropriate limited index.
- Conversation IDs built from sorted UIDs; membership validation needs emulator testing.
- Message creation currently uses server writes; offline queue, retry/idempotency, receipts and pagination are not implemented.
- Plaintext messages: no end-to-end encryption yet.
- Storage, push notifications, abuse/reporting, account deletion, phone verification, and calls are not implemented.
- Rules should be tested in Firebase Emulator Suite before deployment.

## Expanded domain groundwork (Milestone 0.6)

Added typed message lifecycle and message model, profile/username validation helper, privacy settings model, client-side message policy helper, plus message lifecycle and security/privacy design notes. These are source additions only and have not been compiler-tested. Client validation is not a security boundary; server rules must independently enforce limits.


### Milestone 0.7 — durable outbox source scaffold

Added account-scoped SQLite message queue, queue model, queued-first helper, and an explicit idempotent Firestore retry sender. This is source work only; app integration and build validation remain pending.

### Milestone 0.8 — conversation service groundwork

Added a typed conversation model and service for deterministic direct-chat identifiers, membership sanity checks on existing direct chats, and batched per-user chat index updates. This is not yet a secure server-enforced implementation; Firestore rules/backend hardening is a remaining blocker.


### Milestone 0.9: profiles and security scaffolding
- Added `ProfileService` and callable username reservation/lookup functions.
- Firestore rules now deny broad profile reads and restrict chat/message writes.
- Backend sources are not deployed or compiler-verified. App Check enforcement and automated security tests remain release gates.
- Added a block-list service scaffold and rules-level checks against sending when either participant has blocked the other. Existing-chat revocation policy still needs implementation.


### Milestone 1.1: Group foundation
Added typed group metadata, a callable-backed client service, server-side group creation, per-member chat index initialization, and preliminary rules denying direct client writes to group metadata. Group creation currently supports 3–100 members including the creator. This source has not been compiled or runtime tested.

Typing indicators now have a short-lived client service scaffold with privacy rules; the chat UI integration and expiry cleanup/display filtering remain pending.

### Construction milestone: receipts, history and group membership
- Added per-recipient receipt model and service with delivered/read states.
- Added bounded cursor-based message history service.
- Added owner-only backend group-member addition callable and Flutter wrapper.
- Firestore rules now include a receipt subcollection policy and tighter message edit policy.
- These additions are source-only and have not yet been compiled or emulator-tested; construction is still underway.
- Chat screen source now queues text locally before sending and attempts to mark incoming messages read; the screen currently shows a basic sent check indicator only. UI receipt aggregation is still pending.


### Milestone 0.11 — group lifecycle scaffolding
Added server callable scaffolds for owner removal, participant leaving (owner must transfer first), and reaction toggling; added Flutter service wrappers and group lifecycle specification. These remain uncompiled and untested.


### Milestone 0.12 — media storage groundwork
Added an upload service scaffold, file-type/size policy, Firebase Storage rules and documentation. Uploads are not yet wired into message creation and rules remain untested.


### Construction milestone: server message actions
Added callable source for server-validated text editing (15-minute window) and soft deletion, plus a Flutter wrapper. These remain uncompiled/unverified and App Check enforcement is pending.
Added text-forwarding callable source and Flutter wrapper: forwards a non-empty text message into another conversation as a new message authored by the forwarding user. Media forwarding is not included yet.


### Construction update

Added private privacy-settings persistence (`PrivacySettingsService`), best-effort presence writes (`PresenceService`), private subcollection rules, and a transactional group-ownership transfer callable. These source additions are not compiled or tested; presence is not yet exposed to other users and settings are not fully wired into UI/features.


### Construction update

Added private privacy-settings persistence (`PrivacySettingsService`), best-effort presence writes (`PresenceService`), private subcollection rules, and a transactional group-ownership transfer callable. These source additions are not compiled or tested; presence is not yet exposed to other users and settings are not fully wired into UI/features.


## Milestone 1.9 — Contact identity + Quick Add source groundwork
- Contact username snapshots and acknowledgement service for future username-change notices.
- QR quick-add invite client service and backend token scaffold (short-lived, random, single-use).
- Contact-by-UID callable and reciprocal QR redemption, with block checks.
- Added privacy/security design and Firestore owner-only contact reads.
- Camera QR scanning/rendering and live username-change UI are not yet integrated; this milestone is source groundwork, not tested functionality.


## Milestone 2.0
- Added username-change callable groundwork and event fan-out to existing contacts.
- Added username discovery helper service and identity architecture notes.
- Stable UID contact identity; QR scanner UI and event acknowledgement callable remain to be integrated.


## Milestone 2.1 — Contact book foundations
- Contact list stream service, contact removal callable interface, private local aliases, and identity continuity documentation. UI wiring and callable implementation/testing remain outstanding.


## Milestone 2.2 — Chat interactions groundwork
A `ChatInteractionService` callable client was added for replies, message pinning and reactions, plus a backend contract in `docs/specs/chat-interactions.md`. These actions require callable implementation, authorization review and chat UI integration before they can be considered functional.

### Milestone 2.3 — Chat action UI integration (source stage)
- Long-press message menu: reply, reaction, edit (own messages), delete (own messages), pin/unpin, copy, report (received messages).
- Reply selection and composer banner; reply submission uses the callable service interface.
- Action handlers call the existing client service contracts; backend callable availability and permission enforcement remain release blockers.
- This UI integration is source-level only and has not been compiled because Flutter/Dart SDKs are unavailable in this workspace.

### Milestone 2.4 — Media transfer foundations
- Upload progress callback and structured media upload result.
- Media metadata publication separated from upload to support recovery workflows.
- Documented security and release gates for media transfers.
- Voice-note capture/playback, picker integration, upload cancellation/resume and Storage rules remain unintegrated.

### Milestone 2.5 — Server-side chat interaction validation

Added callable Functions for reply creation with validated source-message references, pin state changes with membership/group-owner checks, and report intake with target/message consistency checks. The Flutter report service now submits through the callable rather than writing report records directly from the client. App Check enforcement remains disabled pending app setup; deployment, rules review and abuse/rate limiting remain release gates.


### Milestone 2.6 — Offline outbox recovery APIs

- Added immediate retry reset for account-scoped queued messages.
- Added per-conversation pending summaries and inspection.
- Added recovery semantics documentation; UI integration and compile checks remain pending.
