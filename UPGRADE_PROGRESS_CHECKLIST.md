# Full Upgrade Branch Checklist

Branch: `upgrade/full-redesign`
Baseline: Build #118 / notebook checkpoint (2026-11-30)
Status legend: [x] completed; [~] partial/source-only; [ ] outstanding

## Live progress tracker
- Branch checkpoint: 2026-11-30
- Current stage: connected UI, media workflow, and release validation
- CI: Run #130 (ID 46433363419) completed successfully for commit bae9f71; Moments and chat media updates are queued for fresh branch validation
- Source milestones: branch/checklist isolation; navy/cyan/purple app theme; chat list/navigation; timestamps and receipt indicators; photo/video/voice-note chat upload and playback; Moments camera/gallery capture, captions, progress and immersive viewer; Firebase profile timestamp rule correction and restricted Moment updates
- Not yet verified on latest commit: APK completion, runtime/device behavior, Firebase deployment and full rules test suite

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
- [ ] Profile and username creation/search
- [ ] Direct chats/message send and receive
- [ ] Moments publishing and viewing (photo/video/text)
- [~] Rules audit found profile editor writes `users.updatedAt` but user-document allowlist omitted it; allowlist corrected in branch (deployment not performed). Owner moment updates disabled until constrained schema is implemented.
- [ ] Firebase permissions and Storage behavior
- [ ] Record actual defects

## Phase 1 — Design system
- [x] Initial app-wide De~javu navy/blue + cyan/purple palette applied (theme groundwork; centralized tokens still pending)
- [ ] Typography, spacing, surfaces, icon consistency
- [ ] Accessibility/contrast/touch targets/reduced motion
- [ ] Reusable UI components and transition conventions

## Phase 2 — Chat UI/functionality
- [~] Chat bubbles now show local timestamps; message grouping and final visual pass remain
- [~] Incoming read receipts are written and outgoing bubbles subscribe to receipt state; sent/delivered/read semantics need end-to-end validation
- [~] Reply/reaction/edit/delete/pin/report action sheet exists in source; callable backend availability and end-to-end verification remain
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
- [ ] Actual audio/video calling infrastructure and deployment feasibility
- [ ] Explicitly mark server/infrastructure/device blockers

## Phase 7 — Micro-interactions
- [ ] Loading, empty, error and success states
- [ ] Button/gesture feedback and transitions
- [ ] Motion/battery/resource tuning

## Phase 8 — Release gates
- [ ] Automated tests feasible for affected features
- [ ] Firestore/Storage security review and tests
- [ ] Accessibility/low-resource review
- [ ] Privacy/security architecture gaps documented
- [ ] Analyzer passes
- [ ] Release APK build succeeds
- [ ] Artifact verified and linked
- [ ] User-device regression testing after delivery
- [ ] Changelog/checkpoint and integration PR ready
