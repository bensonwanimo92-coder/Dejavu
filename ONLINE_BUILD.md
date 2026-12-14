# De~javu Android release-mode build

The `De~javu Android APK Builds` GitHub Actions workflow creates the Android scaffold, configures Firebase and the package ID (`com.dejavu.chat`), adds camera/microphone/network permissions, restores Flutter sources, runs Dart analysis, and builds a release-mode APK. It uploads the artifact as `dejavu-release-apk` for 14 days.

## Start and inspect the build
1. Open GitHub → Actions → **De~javu Android APK Builds**.
2. Select the run for `fix/core-messaging-contacts-media` (or the integration branch after merge).
3. Wait for both the Android build and Firebase Functions type-check jobs.
4. Download `dejavu-release-apk` only after the Android job and artifact upload succeed.

## Signing and upgrade safety

A release-mode APK is not automatically signed with the same private key as an APK already installed on a phone. The current workflow does not have a verified existing upload keystore wired into it. Until the exact existing keystore and passwords are configured in GitHub Actions, treat generated APKs as test builds only; installing one may require uninstalling the current app and could risk local app data.

Do not generate a replacement signing key for an upgrade. The original signing key must be recovered and used to sign the new APK if the new build is to update the installed app in place.

Firebase configuration targets project `dejavu-94bc5` and Android package `com.dejavu.chat`. The workflow injects the Worker base URL through `DEJAVU_MEDIA_UPLOAD_URL`.

## Offline queue and validation

The active direct-chat screen sends through Firestore with retry/backoff. A separate conversation-based chat screen contains the durable outbox and media/voice-note flow; it is not yet the active direct-chat route. CI compilation does not prove Firestore permissions, two-account messaging, R2 upload/playback, QR camera access, or WebRTC calling. Those require the deployed Firebase/Cloudflare configuration and physical-device tests.
