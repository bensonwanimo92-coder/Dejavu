# Full Upgrade Branch Checklist

Branch: `upgrade/full-redesign`
Baseline: Build #118 / notebook checkpoint (2026-11-30)
Status legend: [x] completed; [~] partial/source-only; [ ] outstanding

## Live progress tracker
- Branch checkpoint: 2026-11-30
- Current stage: username/profile integration, Spark-compatible media backend, WebRTC calling, and release validation
- CI: Build #204 succeeded on 2026-11-30 at commit `c0460ea8fea86f8eb882ef9f91ff68d6f45c50a1`; Java 21, Flutter setup, source restoration, icon generation, dependency resolution, Dart analysis, release APK build, and artifact upload all passed. Artifact `dejavu-release-apk` (artifact ID `15393670774`) contains `app-release.apk`; artifact expires 2026-12-14. This confirms compilation, not runtime feature behavior.
- Source milestones: branch/checklist isolation; navy/cyan/purple theme; live username availability during onboarding, username lookup and direct-chat launch; profile editor with R2 photo upload; Moments photo/video upload through authenticated Cloudflare R2 Worker with progress; WebRTC audio/video peer calls with Firestore offer/answer/ICE signaling; Metered Open Relay free TURN credential integration (Worker endpoint; owner account/key and deployment pending); chat voice notes, media, replies, reactions, pin/edit/delete.
- Not yet verified: latest-commit APK, R2 Worker/bucket deployment and endpoint variable, Metered Open Relay free account/API key and Worker deployment, two-device call tests, Firebase rules deployment/emulator tests, and Android device regression tests.

## Guardrails / checkpoint
- [x] Branch isolated from `main`
- [x] Progress checklist committed to branch
- [x] Baseline and existing feature inventory reviewed
- [ ] Preserve existing features and verify regressions
- [ ] Commit each coherent phase
- [~] CI failures exposed chat-list syntax and home-navigation enum issues; corrected in commits a145931b and 20534e29; Run #127 validation pending
- [ ] Device testing (requires user; no emulator/device test without permission)

## Phase 0 — Baseline validation
- [ ] User install/test Build #118: auth/onboarding
- [~] Username availability check during setup, atomic reservation, public profile mapping and username-based direct chat search are in source; test on Firebase project pending.
- [ ] Direct chats/message send and receive
- [ ] Moments publishing and viewing (photo/video/text)
- [~] Rules audit found profile editor writes `users.updatedAt` but user-document allowlist omitted it; allowlist corrected in branch (deployment not performed). Owner moment updates disabled until constrained schema is implemented.
- [~] Profile/Moments media switched to authenticated R2 Worker to avoid Spark Storage restrictions; Worker and R2 bucket still need deployment. Chat attachments/voice notes still use Firebase Storage and therefore remain blocked on Spark.
- [ ] Record actual defects

## Phase 1 — Design system
- [x] Initial app-wide De~javu navy/blue + cyan/purple palette applied (theme groundwork; centralized tokens still pending)
- [ ] Typography, spacing, surfaces, icon consistency
- [ ] Accessibility/contrast/touch targets/reduced motion
- [ ] Reusable UI components and transition conventions

## Phase 2 — Chat UI/functionality
- [~] Chat bubbles now show local timestamps; message grouping and final visual pass remain
- [~] Incoming read receipts are written and outgoing bubbles subscribe to receipt state; sent/delivered/read semantics need end-to-end validation
- [~] Reply/reaction/edit/delete/pin Firestore-native writes and rules in source; report flow and end-to-end rules verification remain
- [ ] Keyboard/composer/scroll behavior
- [~] Per-chat wallpaper choices and navy/cyan/purple app-wide theme are in source; persistence/accessibility review remains
- [ ] Search, pagination, pin/archive/mute/unread audit
- [ ] Offline outbox/reconciliation audit

## Phase 3 — Moments
- [ ] Immersive story viewer/progress/swipe
- [~] Text/photo/video routes and immersive viewer with zoom, video playback, scrubbing and speed control implemented in source (Run #130 analyzer passed; APK/device verification pending)
- [~] Photo rendering and in-app video playback added to chat media bubbles; device verification pending
- [~] Text/photo/video composer supports camera/gallery capture and captions; preview still pending
- [~] Visible upload progress added; cancellation/retry and upload recovery remain
- [ ] Reactions/replies
- [ ] Audience/privacy
- [ ] 24-hour expiration enforcement
- [ ] Compression/low-data controls

## Phase 4 — Home/navigation
- [x] Animated tab fade and selected icon states added (source committed)
- [~] Removed unsupported NavigationBar labelBehavior setting; branch CI validation pending
- [ ] Improve shortcuts and discovery
- [ ] Reduce clutter; accessible gesture alternatives

## Phase 5 — Profile/identity/privacy
- [~] Profile setup/editor/avatar upload source exists; runtime and rules verification pending
- [ ] Username availability/search/change flow
- [~] Private privacy preference controls and presence service exist; enforcement across features remains pending
- [ ] Theme/personalization
- [ ] QR/contact integration review

## Phase 6 — Communication/calls
- [~] Voice-note recording, upload and playback implemented in source with microphone permission and AAC upload; latest CI/device validation pending
- [ ] Calls UI/history
- [~] WebRTC peer signalling and Metered Open Relay free TURN integration added in Worker source; owner must create free Metered account, configure app name/API key in Worker, deploy and complete two-device tests. STUN remains fallback. No paid Cloudflare TURN.
- [ ] Explicitly mark server/infrastructure/device blockers

## Phase 7 — Micro-interactions
- [ ] Loading, empty, error and success states
- [ ] Button/gesture feedback and transitions
- [ ] Motion/battery/resource tuning

## Phase 8 — Release gates
- [ ] Automated tests feasible for affected features
- [ ] Firestore/Storage security review and tests
- [ ] Accessibility/low-resource review
- [~] Remaining gaps documented: Moments audience enforcement, preference enforcement, callable-backed group/contact workflows on Spark, translation provider, calling infrastructure and rule-emulator coverage
- [x] Analyzer passes (Build #204)
- [x] Release APK build succeeds (Build #204)
- [x] Artifact verified and linked (Build #204; APK present in ZIP)
- [ ] User-device regression testing after delivery
- [~] Changelog/checkpoint updated; integration PR not yet ready

## Metered Open Relay decision (2026-11-30)
- [x] Owner approved Metered Open Relay free tier only; no paid Cloudflare TURN or paid Metered upgrade.
- [~] Worker source now requests Open Relay ICE servers from Metered using server-side configuration; credentials are not embedded in the APK.
- [ ] Owner creates free Metered account and supplies app name/API key through Cloudflare Worker settings.
- [ ] Deploy Worker and validate TURN credentials.
- [ ] Monitor 20 GB/month free TURN allowance and verify no billing/overage option is enabled.


## Build #204 source audit — 2026-11-30
- [x] Splash source contains the requested chat-bubble convergence animation and greetings including “Hae Wanimoo” and “Hello Benson”. Note: a second brand-intro sequence also runs in AuthGate, so startup currently has multiple consecutive intro stages and needs a UX timing pass.
- [~] Username: onboarding availability check, transactional reservation, public profile mapping and username lookup/direct-chat flow exist in source. Username rename is explicitly unsupported; Firebase runtime/rules verification pending.
- [~] Profile: editable display name/bio and avatar selection use the R2 uploader. Live upload depends on the undeployed Worker, R2 bucket/domain, Firebase Web API key secret and Actions variable.
- [~] Moments: text/photo/video capture, captions, upload progress, viewer and video controls exist in source. The feed filters records by expiresAt and creation caps expiry at 24h, but no audience/privacy enforcement, expiry cleanup job, reactions/replies, low-data compression controls, or cancel/retry recovery are present/verified. R2 deployment remains a blocker.
- [~] Calls: WebRTC peer connection, Firestore offer/answer/ICE signaling, mute/camera/end controls and incoming-call acceptance UI exist in source. Metered credentials/Worker are not configured; current fallback is STUN-only. No ringtone/push notification or call history. Two-device connectivity is untested.
- [~] Chat: timestamps, receipt indicators, text outbox/retry, reply and pin/reaction/edit/delete paths, photo/video message UI and voice-note recording/playback source are present. Chat media and voice-note upload still use Firebase Storage and therefore are not Spark-compatible; group workflows, pagination/search/archive/mute and full sync/security validation remain incomplete.
- [~] Translation: settings UI and Firestore preference persistence exist, but no translation provider/API integration or translated-message flow exists. Do not describe this as a working translation engine.
- [~] Design: navy/cyan/purple Material theme and animated tab transitions exist. Broader typography/spacing/accessibility/reduced-motion/systematic polish is incomplete and no device screenshot review was performed.
- [ ] Backend/release validation: Firestore rules in this branch are not deployed or emulator-tested; R2 Worker is not deployed; Metered free TURN account/key and Worker deployment are pending; Android 15 device and two-device call tests are not performed.

## Current core-upgrade audit — 2026-12-14

Working branch: `fix/core-messaging-contacts-media`  
Integration PR: [#7](https://github.com/bensonwanimo92-coder/Dejavu/pull/7) against `ui/mockup-replica`.

### Implemented in this branch
- [x] Added a persistent Contacts tab; username-added contacts are stored through the existing authenticated `addContactByUid` callable and can open a direct chat.
- [x] Corrected Firestore conversation rules so `/conversations/{id}` is top-level, not accidentally nested under `/users/{uid}`.
- [x] Kept the active app's direct chat path `/chats/{chatId}` and aligned call authorization with that actual path.
- [x] Added member-scoped rules for conversation text/media messages, receipts and reactions.
- [x] Aligned new account creation and profile updates with the exact Firestore fields/timestamps written by the active app.
- [x] Changed the Settings profile route to use the R2-backed profile editor instead of saving a local device file path as a public photo URL.
- [x] Changed R2 uploads to stream while the request is in progress and added bounded network timeouts.
- [x] Added Moment expiry timestamps and hid expired Moments from Home, Moments and profile grids.
- [x] Made the active chat respect the read-receipt preference.
- [x] Corrected the Worker secret name in setup documentation to `FIREBASE_WEB_KEY`.
- [x] Added a CI job to type-check Firebase Functions.

### Release gates — not yet verified
- [ ] Latest Android release build and Functions type-check must pass on the final branch head.
- [ ] Deploy the updated Firestore rules and Firebase Functions to project `dejavu-94bc5`.
- [ ] Verify username lookup, contact save and two-account messaging on two separate accounts.
- [ ] Verify QR scanning and camera permission on a physical Android phone.
- [ ] Verify R2 profile and Moment upload/playback on a second account.
- [ ] Configure the approved free Metered Open Relay credentials in the Cloudflare Worker and verify audio/video calls on two physical devices and different networks.
- [ ] Connect a production translation provider; the translation preference is not an active translation engine yet.
- [ ] Confirm the existing Android release signing key is available before distributing an upgrade APK.

A successful compile is not end-to-end proof. Do not mark the above runtime or deployment gates complete until evidence is available.
