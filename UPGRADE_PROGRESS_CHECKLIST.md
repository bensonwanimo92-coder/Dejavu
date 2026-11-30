# Full Upgrade Branch Checklist

Branch: `upgrade/full-redesign`
Baseline: Build #118 / notebook checkpoint (2026-11-30)
Status legend: [x] completed; [~] partial/source-only; [ ] outstanding\n\n## Live progress tracker\n- Branch checkpoint: 2026-11-30\n- Current stage: grouped feature implementation and Firebase rule alignment\n- CI: Run #130 (ID 46433363419) analyzer passed; release APK build in progress at last check\n- Source milestones: branch/checklist isolation, initial palette, chat-list presentation/new-chat entry, Moments immersive viewer controls, home tab transitions, chat/home compile corrections; Firebase profile timestamp rule corrected and owner-only moment updates disabled pending safe schema\n- Not yet verified: release APK completion, runtime/device behavior, Firebase deployment and full rules test suite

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
- [ ] Modern message layout, grouping, timestamps
- [ ] Sent/delivered/read indicators and error/retry
- [ ] Replies, reactions, contextual action UI
- [ ] Keyboard/composer/scroll behavior
- [ ] Wallpaper/theme options
- [ ] Search, pagination, pin/archive/mute/unread audit
- [ ] Offline outbox/reconciliation audit

## Phase 3 — Moments
- [ ] Immersive story viewer/progress/swipe
- [~] Text/photo/video routes and immersive viewer with zoom, video playback, scrubbing and speed control implemented in source (Run #130 analyzer passed; APK/device verification pending)\n- [ ] Real photo and video playback
- [ ] Text/photo/video compose, preview and caption
- [ ] Upload progress, cancellation/retry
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
- [ ] Profile editor/view and avatar
- [ ] Username availability/search/change flow
- [ ] Presence and privacy controls
- [ ] Theme/personalization
- [ ] QR/contact integration review

## Phase 6 — Communication/calls
- [ ] Voice note recording, upload, playback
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
