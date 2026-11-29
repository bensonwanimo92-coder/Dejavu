# De~javu cloud prototype build

The GitHub Actions workflow creates Android scaffolding when absent, copies the Firebase Android configuration into the scaffold, configures the Google Services Gradle plugin and application ID (`com.dejavu.chat`), fetches Flutter packages, runs analysis as a non-blocking diagnostic, builds a debug APK, and uploads it as a 14-day artifact.

## Start the cloud build
1. Upload this prepared source tree to a GitHub repository (or add the workflow to the existing De~javu repo).
2. In GitHub, open **Actions** → **De~javu Android Prototype** → **Run workflow** (manual trigger), or push to `main`/`master`.
3. Check the Build debug APK step and overall run result.
4. On success, open the workflow run and download the **dejavu-debug-prototype** artifact.

The APK is debug-signed for prototype installation, not release-signed. No release keystore or passwords are included. Firebase configuration targets project `dejavu-94bc5` and Android package `com.dejavu.chat`.

### Offline queue recovery
The chat screen attempts to drain the account-scoped durable outbox when opened, after connectivity changes, on app resume, and periodically (30 seconds). Failed messages remain in SQLite and use the existing backoff schedule. Device testing is still required to validate connectivity plugin behavior and Firebase permissions.
