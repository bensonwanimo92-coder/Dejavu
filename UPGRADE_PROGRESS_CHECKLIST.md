# Full Upgrade Branch Checklist

Branch: `upgrade/full-redesign`
Baseline: Build #118 / notebook checkpoint (2026-11-30)
Status legend: [x] completed; [~] partial/source-only; [ ] outstanding

## Live progress tracker
- Branch checkpoint: 2026-11-30
- Current stage: username/profile integration, Spark-compatible media backend, WebRTC calling, and release validation
- CI: Earlier analysis exposed malformed username availability insertion and 10 lint findings; profile service was rewritten cleanly and lint findings fixed. Latest branch build is pending after the consolidated changes.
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
- [ ] Analyzer passes
- [ ] Release APK build succeeds
- [ ] Artifact verified and linked
- [ ] User-device regression testing after delivery
- [ ] Changelog/checkpoint and integration PR ready

## Metered Open Relay decision (2026-11-30)
- [x] Owner approved Metered Open Relay free tier only; no paid Cloudflare TURN or paid Metered upgrade.
- [~] Worker source now requests Open Relay ICE servers from Metered using server-side configuration; credentials are not embedded in the APK.
- [ ] Owner creates free Metered account and supplies app name/API key through Cloudflare Worker settings.
- [ ] Deploy Worker and validate TURN credentials.
- [ ] Monitor 20 GB/month free TURN allowance and verify no billing/overage option is enabled.
