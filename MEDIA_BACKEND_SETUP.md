# De~javu media and calling deployment notes

## Why profile/Moments media uses R2
Firebase Cloud Storage access is unavailable while the Firebase project remains on Spark (Google requires Blaze for Cloud Storage from 3 February 2026). This branch routes profile photos and photo/video Moments through an authenticated Cloudflare R2 Worker instead. Firestore remains the identity and metadata store.

## Deploy the R2 media Worker
1. In Cloudflare, create an R2 bucket named `dejavu-media`.
2. Enable public reads for that bucket using an R2.dev URL or, preferably, a custom media domain. Copy that public base URL (without a trailing slash).
3. From the repository root, install/run Wrangler and deploy:
   ```sh
   npx wrangler deploy
   ```
4. Set the Firebase Web API key as a Worker secret (use the API key already registered to Firebase project `dejavu-94bc5`; do not commit it as a Worker source constant):
   ```sh
   npx wrangler secret put FIREBASE_WEB_API_KEY
   ```
5. Set the Worker's `MEDIA_PUBLIC_BASE_URL` variable to the R2 public domain in Cloudflare Worker settings. The R2 bucket binding is declared in `wrangler.toml`.
6. Confirm the Worker URL responds to `POST /upload` only when given a valid Firebase ID token.

## Wire the Android build to the Worker
- In GitHub repository Settings → Secrets and variables → Actions → Variables, create `DEJAVU_MEDIA_UPLOAD_URL` with the Worker base URL, e.g. `https://your-worker.your-account.workers.dev` (no `/upload` suffix).
- Run the `De~javu Android APK Builds` workflow on `upgrade/full-redesign`.
- Profile photos are capped at 5 MB; Moments photos/videos are capped at 30 MB. The Worker checks Firebase authentication, owner-scopes object paths and enforces media type/size limits.

## Audio/video calls
The app now includes WebRTC peer connections and Firestore offer/answer/ICE signaling. The source includes public STUN servers for initial connectivity. For dependable calls across mobile carriers, corporate Wi-Fi and symmetric NAT, configure a TURN relay. STUN-only calls are best-effort and must not be described as production-reliable. Do not commit TURN credentials; supply them through secure build-time configuration once a TURN provider is selected.

## Still requiring real-world verification
- Deploy Firestore rules from this branch and run Firestore Rules Emulator tests.
- Deploy the R2 Worker and configure the GitHub Actions variable above.
- Test profile upload, Moment upload/playback, incoming call, audio call, video call, mute/camera controls and call teardown on two physical devices.
