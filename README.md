# De~javu

Android-first Flutter messaging app using Firebase Authentication and Cloud Firestore, Firebase callable functions for identity/contact operations, and Cloudflare R2 for media files.

## Core application flows

- Email/password registration and sign-in.
- First-time profile setup with a unique lowercase username.
- Username lookup and persistent contacts, including QR-code contact discovery.
- Direct one-to-one text chats between separate Firebase accounts.
- Read receipts and chat list previews.
- Profile photo upload to Cloudflare R2 and profile metadata in Firestore.
- Text, photo and short-video Moments, uploaded to R2 and displayed in the feed.
- WebRTC audio/video call screens with Firestore offer/answer/ICE signalling.
- Group/conversation backend functions and additional chat interaction services.

## Backend configuration

### Firebase

- Project ID: `dejavu-94bc5`
- Enable Email/Password Authentication.
- Deploy the callable functions from `functions/` for username lookup, contact add/remove, username changes and group operations.
- Review and publish `firestore.rules` only after checking the current branch version.
- Deploy indexes from `firestore.indexes.json` when prompted by Firestore.

### Cloudflare R2

- Worker name: `dejavu`
- R2 bucket: `dejavu`
- Worker secret: `FIREBASE_WEB_KEY` (Firebase Web API key; keep it in Worker secrets, never commit it).
- Worker variable: `MEDIA_PUBLIC_BASE_URL` (the bucket's public base URL).
- GitHub Actions variable: `DEJAVU_MEDIA_UPLOAD_URL` (Worker base URL, without `/upload`).
- Profile images: maximum 5 MB.
- Moment media: maximum 30 MB.
- Chat media: maximum 40 MB.

The worker authenticates Firebase ID tokens before accepting uploads. Public R2 object URLs are readable by anyone who has the URL; do not upload sensitive/private files.

### Audio/video calling

The app includes WebRTC signalling and a Metered Open Relay credential endpoint. Reliable mobile-network calling requires the free Metered Open Relay app name and API key to be configured as Worker settings (`METERED_APP_NAME` and secret `METERED_TURN_API_KEY`). The app falls back to STUN if TURN is not configured; STUN-only calls are not guaranteed to connect across carrier NATs. Do not enable paid TURN services.

## Android build

GitHub Actions creates the Android scaffold, applies the De~javu package ID and required camera/microphone/network permissions, restores Flutter source files, runs Dart analysis, and builds a release APK. The workflow passes `DEJAVU_MEDIA_UPLOAD_URL` into the app.

A successful compile is not proof of runtime correctness. Before distributing a production upgrade APK, verify:
1. Firebase functions and Firestore rules are deployed to project `dejavu-94bc5`.
2. Two separate accounts can add each other, exchange messages and see saved contacts.
3. QR camera permission and scanning work on a physical Android phone.
4. Profile and Moment uploads complete and media displays on a second account.
5. Audio/video calls connect between two physical devices on different networks.
6. APK signing uses the same existing upload key as the currently installed app.

## Known release gates

- Runtime verification on two physical Android devices is still required.
- Metered TURN credentials must be configured and tested; STUN fallback alone is not a reliable calling solution.
- Automatic message translation is not yet connected to a production translation provider.
- The release-signing key must be confirmed before an APK can safely upgrade an existing installation.
