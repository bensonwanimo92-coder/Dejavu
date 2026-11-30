# De~javu UI & Interaction Redesign Notebook

Status: roadmap and source-audit checkpoint. This notebook does not claim the listed redesigns are implemented.

## Guardrails
- Preserve existing working functionality and service integrations; redesign around them rather than replacing them.
- Make upgrades incremental, with focused commits and CI analyzer/build checks.
- Do not mark features complete without source verification and user/device testing where required.
- Keep the app lightweight: modest animation, media compression/limits, explicit data-saving controls.
- Respect Firebase Spark constraints; do not assume deployable Cloud Functions or Blaze-only services.
- Avoid emulator/device testing unless the user authorizes it.

## Phase 0 — Test Build #118
- [ ] Install and test the APK on the user's device.
- [ ] Validate authentication/onboarding, profile, username creation/search, chats, and Moments publishing/viewing.
- [ ] Record bugs and missing features before redesign.
- [ ] Verify Firebase rules/Storage behavior from the app.

## Phase 1 — Visual and interaction system
- [ ] Establish consistent De~javu design tokens (navy/blue, cyan, restrained purple; typography; spacing; surface depth; iconography).
- [ ] Define accessibility, contrast, motion-reduction, touch target and low-data principles.
- [ ] Create reusable UI elements and transition conventions; avoid wholesale rewrites.

## Phase 2 — Chat experience
- [ ] Refine message bubble shapes, spacing, timestamps and grouping.
- [ ] Improve message status (sent/delivered/read) presentation and error/retry feedback.
- [ ] Design contextual actions, reply previews, reaction picker and action sheet.
- [ ] Smooth chat entry, scrolling and keyboard/composer behavior.
- [ ] Add thoughtful wallpaper/theme options and user-level preferences.
- [ ] Review pagination, search, pinned/archived/muted chats, unread counts and offline queue consistency; gaps remain feature work, not just styling.

## Phase 3 — Moments
- [ ] Immersive viewer with swipe/transition and progress indicators.
- [ ] Photo and video playback UI, controls, captions, reactions and replies.
- [ ] Better create/publish flow with progress, cancel/retry and preview.
- [ ] Audience/privacy controls and expiry behavior (24-hour lifecycle).
- [ ] Efficient media handling and low-data options.

## Phase 4 — Navigation and home
- [ ] Rework navigation hierarchy, active-state feedback and contextual shortcuts.
- [ ] Reduce visual clutter and improve discoverability.
- [ ] Evaluate gestures only where they remain accessible and discoverable.

## Phase 5 — Profile and identity
- [ ] Refined profile card and editable profile details.
- [ ] Username discovery/change workflow and continuity safeguards.
- [ ] Presence/status controls and privacy.
- [ ] Personalization and themes.

## Phase 6 — Communication and calling
- [ ] Voice-note recording/playback UI and waveform/recording feedback.
- [ ] Calls screen and call history UI.
- [ ] Actual audio/video calling remains separate implementation requiring appropriate infrastructure and testing; do not claim it is ready.

## Phase 7 — Micro-interactions
- [ ] Button feedback, transitions, skeleton/loading/error/empty states.
- [ ] Gesture and animation tuning; respect reduced-motion preferences.
- [ ] Ensure animations don't increase battery, memory or data costs unnecessarily.

## Phase 8 — Quality and release gates
- [ ] Test on the user's actual device after APK delivery.
- [ ] Automated tests where feasible; Firebase rules tests and integration checks.
- [ ] Accessibility and low-resource review.
- [ ] Security/privacy review; evaluate encryption architecture separately.
- [ ] Keep a changelog and checkpoint commits; no silent removal of earlier features.

## Source audit observations (Nov 30, 2026)
- Chat screen source contains reply, outbox/connectivity, receipt and interaction service integrations; their full behavior still needs device verification.
- Moments source contains photo, video and text publishing paths; viewer, controls, privacy and expiration still need verification.
- Home navigation currently has a basic Chats/Moments/Calls/Settings navigation shell; Calls currently displays a not-integrated placeholder.
- This is an initial audit, not a complete code audit.