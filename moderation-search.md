# De~javu moderation and search design

## Reports
- Users can report accounts or specific messages with a fixed reason and bounded optional description.
- Report evidence must be access-restricted to moderation staff and retention-limited.
- Submission API must rate-limit, validate membership/evidence and prevent report spam.
- Client report submission is only a scaffold; Firestore rules must prevent users from reading reports or changing status.
- Blocking is distinct from reporting; offer both and confirm blocking separately.

## Message search
- Client search uses a small token field only as a prototype mechanism; it is not general full-text search.
- Token generation must be performed on trusted server or validated pipeline; limit token count and token length.
- Avoid storing plaintext searchable tokens for E2EE content. Encrypted conversations require on-device search only.
- Search results must be membership-authorized and bounded. Never expose global message search.

## Abuse and privacy release gates
- Reports, blocks and privacy preferences need server enforcement.
- Do not retain sensitive report evidence indefinitely; define retention and appeal procedures.
- Moderation access, logging and data export/deletion behavior must be documented.
