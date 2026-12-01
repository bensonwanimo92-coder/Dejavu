# De~javu feature inventory (pre-test build checklist)

## Accounts
- [ ] email/phone authentication options decision
- [ ] profile onboarding, unique username reservation, avatar, bio
- [ ] password recovery, verification, sessions/device management
- [ ] account deletion and data export

## Chat
- [ ] direct and group chat; create/reconcile deterministic direct IDs
- [ ] text, emoji, replies, reactions, edit, delete, forward
- [ ] delivery/read receipts, typing, presence privacy
- [ ] pagination, search, pin/archive/mute, unread counts
- [ ] durable offline queue, retry, idempotency, sync reconciliation

## Media
- [ ] photo, video, audio/voice note, document, location
- [ ] upload progress, retry, compression, size limits, download controls
- [ ] malware/abuse handling, access control, retention and cleanup

## Privacy & safety
- [ ] block/report, spam limits, group invite controls
- [ ] disappearing messages, app lock, privacy settings
- [ ] E2EE design and implementation; key/device verification

## Groups & Moments
- [ ] roles, permissions, invite links, membership lifecycle
- [ ] polls, announcement, events/action items
- [ ] optional Moments/status with audience controls and expiration

## Calls & optional intelligence
- [ ] audio/video calling, call history, connection recovery
- [ ] opt-in AI chat search/summaries/tasks; user-consent and privacy boundary

## Release quality
- [ ] low-data/RAM/battery budgets, accessibility, localization
- [ ] analytics opt-in/transparent, crash diagnostics, support
- [ ] build reproducibility, CI, unit/widget/integration tests, security review

### Construction update 0.9
- [x] Profile-service scaffold (display name, bio)
- [x] Username reservation callable (normalized, transactional, reserved names)
- [x] Username lookup callable returns minimal lookup payload
- [x] Remove broad user-profile reads in Firestore rules
- [x] Restrict conversation summary updates and message mutations
- [ ] Enable App Check enforcement for callables after client integration
- [ ] Add automated rule tests and callable tests
- [ ] Username rename/release and account deletion cleanup workflow
- [x] Block-list client service scaffold
- [x] Rules-level block checks for direct-chat creation and message creation
- [ ] Block rule emulator tests; block-existing-chat policy and UX


### Construction additions (group foundations)
- [x] Group metadata model
- [x] Callable-based group creation scaffold (3–100 participants)
- [x] Server-authoritative owner and member list at creation
- [x] Block-list check against creator
- [ ] Group member management (add/remove/leave)
- [ ] Roles, permissions, invitations and join links
- [ ] Group rule integration tests

- [x] Typing-indicator service and short-lived expiry rule scaffold

### Construction additions (source-only; not runtime-verified)
- [x] Recipient-specific receipt model/service (delivered/read, monotonic read)
- [x] Bounded cursor history service (30 default, 50 max)
- [x] Server callable to add a group member (owner-only, blocked-user check, cap)
- [x] Client callable wrapper for group member addition
- [ ] Receipt UI integration, group receipt aggregation and emulator tests
- [ ] Group removal/leave/admin/ownership transfer/invite lifecycle
- [x] Chat screen now attempts durable outbox queue/send and marks incoming messages read (source integration)


## Group lifecycle source progress (0.11)
- [x] Owner remove-member callable scaffold
- [x] Member leave-group callable scaffold (owner transfer prerequisite)
- [x] Server callable reaction toggle scaffold
- [ ] Ownership transfer and role permissions
- [ ] Invite link controls and expiry
- [ ] Test callable transactions and index consistency


## Media groundwork (0.12)
- [x] Storage upload scaffold and client policy
- [x] Storage rules scaffold for member access
- [ ] Integrate upload progress and metadata into chat messages
- [ ] Compression, cancellation, cleanup, download controls and tests


Privacy/presence groundwork: private privacy-settings persistence and best-effort presence service added; preference enforcement and UI wiring pending. Group ownership transfer callable scaffold added; tests/deployment pending.


Privacy/presence groundwork: private privacy-settings persistence and best-effort presence service added; preference enforcement and UI wiring pending. Group ownership transfer callable scaffold added; tests/deployment pending.


### Contacts / identity
- [x] Contact UID-based client service, username acknowledgement scaffold
- [x] Expiring QR quick-add invite backend scaffold
- [ ] QR scanner and QR display UI integration
- [ ] Live username-change alert UI and transactional username-change/history migration

- [x] Milestone 2.0 groundwork: username-change events and username discovery service (not yet UI-integrated or tested).


## Milestone 2.1 — Contact book foundations
- Contact list stream service, contact removal callable interface, private local aliases, and identity continuity documentation. UI wiring and callable implementation/testing remain outstanding.


## Milestone 2.2 — Chat interaction service groundwork
- Added callable client service for reply, pin/unpin and reaction interactions.
- Added backend contract and security/UI integration release gates.
- This is service/spec groundwork only; callable implementations and chat-screen action sheet are not yet integrated or verified.


## Integrated UI/media pass — 2026-11-30 (source-level)
- [x] Chat bubbles display message timestamps.
- [x] Outgoing chat bubbles subscribe to recipient receipt documents and display receipt-state iconography.
- [x] Moments composer supports text, photo/video from gallery, camera capture, captions and upload progress UI.
- [x] Moments viewer supports zoomable photos and video playback controls.
- [x] App-wide Material theme aligned to navy, cyan and restrained purple.
- [ ] Device verification, receipt preference enforcement, Moments audience enforcement, upload cancellation/retry and complete media/chat integration.


## Voice notes — 2026-11-30 (source-level)
- [x] Microphone permission added to generated Android manifest during CI scaffold.
- [x] AAC voice recording to app temporary storage with elapsed timer and stop/send action.
- [x] Voice-note upload uses authenticated conversation-scoped Storage path and publishes constrained media message metadata.
- [x] Chat media bubble includes audio playback controls.
- [ ] CI build, microphone permission prompt, playback and Firebase Storage/rules device verification.


## Spark-compatible chat interaction pass — 2026-11-30 (source-level)
- [x] Reply messages created transactionally in Firestore with parent-message quote validation.
- [x] Reactions stored per-user under each message with allowlisted emoji and member-only rules.
- [x] Pin/unpin constrained to the three pin metadata fields and authenticated conversation members.
- [x] Edit/delete moved from callable Cloud Functions to sender-authorized Firestore updates/deletes.
- [x] Chat UI displays aggregate reaction counts.
- [x] Storage rules line endings normalized; Firestore user-document allowlist includes profile update and translation preference fields with constrained translation settings.
- [ ] Deploy and emulator-test Firestore/Storage rules; verify Spark-project behavior on Android.

## Remaining integration blockers
- Actual voice/video calls require a signaling/media transport implementation and reliable TURN infrastructure; no production calling provider credentials are configured.
- Universal translation currently stores preferences only; no translation engine/provider is connected.
- Moments audience privacy preferences are stored but not yet enforced in Moment reads/queries; treat as incomplete.
- Group/contact/QR features still contain callable Cloud Functions dependencies and need Spark-compatible replacements or an explicitly approved backend plan.


## Username, R2 media and calling — 2026-11-30 (source-level)
- [x] Username availability check queries the authoritative `usernames/{username}` reservation before submission.
- [x] Username reservation remains transactional; username lookup launches direct chat from the New Chat dialog.
- [x] Profile editor now shows the public username and sends avatar uploads to an authenticated Cloudflare R2 Worker instead of Firebase Storage.
- [x] Photo/video Moments upload to R2 with upload progress; Firestore stores the public media URL and 24-hour expiry metadata.
- [x] Worker verifies Firebase ID tokens, owner-scopes R2 object keys, restricts media scopes/types and enforces actual byte limits (5 MB profile, 30 MB Moments).
- [x] WebRTC audio/video calling UI, media capture, Firestore offer/answer/ICE signaling, mute/camera toggles and call teardown added.
- [x] Incoming-call inbox added to Calls tab; calls are restricted to direct-chat participants by Firestore rules.
- [x] Optional authenticated Worker endpoint issues short-lived Cloudflare TURN credentials; no paid TURN key is configured.
- [ ] Deploy R2 bucket and Worker, set `FIREBASE_WEB_API_KEY` and `MEDIA_PUBLIC_BASE_URL`, then set GitHub Actions variable `DEJAVU_MEDIA_UPLOAD_URL`.
- [ ] Deploy/test Firestore rules; configure paid TURN relay only with owner approval; two-device audio/video call tests.
- [ ] Latest CI analyzer and APK build; device testing and full regression.

## Explicit storage boundary
- Profile photos and Moments no longer rely on Firebase Storage in source. Direct-chat attachments and voice-note uploads still use Firebase Storage and will fail while the Firebase project remains on Spark. Migrate those to authenticated R2/private media delivery before claiming all media uploads work on Spark.
