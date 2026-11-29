# De~javu media transfer design

## Current source foundation
- Upload size and MIME allow-list policy centralized in `MediaPolicy`.
- Storage upload returns a typed metadata result and exposes progress callback.
- Media message metadata publication is separated from the upload operation.

## Required before user testing/release
- Validate MIME by inspecting bytes and use a picker that provides trustworthy file paths.
- Firebase Storage rules must validate authenticated membership in the conversation, path UID, metadata, and content limits. Client limits are not security boundaries.
- Firestore rules must validate membership and permitted message fields, reject forged sender IDs and media URLs, and enforce rate/size limits.
- Prefer authenticated access to media over long-lived download URLs; URL revocation and leakage risks must be evaluated.
- Add cancellation, resumable retry, orphan-upload cleanup, thumbnails, image compression, video transcoding, audio/voice-note capture, playback, and message deletion cleanup.
- Media metadata must be idempotent and deduplicated; reconcile upload completed but metadata write failed.
- Do not store private message content in analytics or notification previews by default.
