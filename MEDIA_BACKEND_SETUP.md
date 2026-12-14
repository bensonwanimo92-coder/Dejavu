# De~javu media and calling deployment notes

## Why profile/Moments media uses R2
Firebase Cloud Storage access is unavailable while the Firebase project remains on Spark (Google requires Blaze for Cloud Storage from 3 February 2026). This branch routes profile photos and photo/video Moments through an authenticated Cloudflare R2 Worker instead. Firestore remains the identity and metadata store.

## Deploy the R2 media Worker
1. The Cloudflare R2 bucket is named `dejavu`.
2. Its public development base URL is `https://pub-cf5bf4c27ef3477f86451b888f43b064.r2.dev`. This allows anyone with an object URL to read that object; do not upload private or sensitive files. A custom domain is preferable before broad production use.
3. The R2 binding in `wrangler.toml` points to bucket `dejavu`, and `MEDIA_PUBLIC_BASE_URL` is set to the supplied R2.dev URL.
4. From the repository root, deploy the Worker:
   ```sh
   npx wrangler deploy
   ```
5. Set the Firebase Web API key as a Worker secret (use the API key already registered to Firebase project `dejavu-94bc5`; do not commit it):
   ```sh
   npx wrangler secret put FIREBASE_WEB_KEY
   ```
6. Confirm the deployed Worker URL is available. Upload requests must include a valid Firebase ID token and use `POST /upload`.

## Wire the Android build to the Worker
- In GitHub repository Settings → Secrets and variables → Actions → Variables, create `DEJAVU_MEDIA_UPLOAD_URL` with the Worker base URL, e.g. `https://your-worker.your-account.workers.dev` (no `/upload` suffix).
- Run the `De~javu Android APK Builds` workflow on the active upgrade branch; the workflow injects the Worker URL through `DEJAVU_MEDIA_UPLOAD_URL`.
- Profile photos are capped at 5 MB; Moments photos/videos are capped at 30 MB. The Worker checks Firebase authentication, owner-scopes object paths and enforces media type/size limits.

## Audio/video calls
The app includes WebRTC peer connections and Firestore offer/answer/ICE signaling. For dependable calls across mobile carriers, configure a TURN relay. STUN-only calls are best-effort and must not be described as production-reliable.

## Free TURN relay for audio/video calling (Metered Open Relay)
- Use Metered Open Relay's free allowance only. Create a free account at https://dashboard.metered.ca/ and obtain the Open Relay TURN API key and app name. Do not enable a paid plan.
- In Cloudflare Worker settings, add `METERED_APP_NAME` as a plain variable and add `METERED_TURN_API_KEY` as a Worker secret. Never paste the key into chat, Flutter source, GitHub commits, or the APK.
- Alternatively, from the repository root:
  ```sh
  npx wrangler secret put METERED_TURN_API_KEY
  ```
  Set `METERED_APP_NAME` in Worker Variables, then run `npx wrangler deploy`.
- If Metered is not configured, calls fall back to STUN and may fail on restrictive networks. Verify calls on two physical devices before claiming they work reliably.
- Do not configure paid Cloudflare TURN.

## Still requiring real-world verification
- Deploy the R2 Worker and set the GitHub Actions variable `DEJAVU_MEDIA_UPLOAD_URL`.
- Configure the Firebase Web API key as a Worker secret.
- Test profile upload and Moment upload/playback on a physical Android device.
- Create/configure the free Metered relay and test audio/video calls on two physical devices and different mobile networks.
