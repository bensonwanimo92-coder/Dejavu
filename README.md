# De~javu — Spark-plan Flutter messaging app

Android-first Flutter messaging app using Firebase Authentication and Cloud Firestore only.

## Firebase plan constraints

This branch is intentionally compatible with the Firebase Spark (free) plan:
- Uses Firebase Authentication and Cloud Firestore from the Flutter client.
- Does not call Cloud Functions or Firebase Extensions.
- Does not use Firebase Storage.
- Does not require Vertex AI, Cloud Scheduler, or another Blaze-only service.
- Firestore local persistence is explicitly enabled. Firestore queues offline writes and synchronizes them when the device reconnects.
- Text-message sends use a stable message ID and retry with exponential backoff.

## Implemented screens

- Email/password sign-in and registration with a unique lowercase username.
- Auth gate and profile completion.
- Chats list using `chats/{chatId}`, with deterministic sorted-UID chat IDs and an unread-message dot.
- Incoming messages are marked read when the conversation is opened; the chat-list dot clears when no unread incoming messages remain.
- Username lookup in `users`; missing usernames display **User not found**.
- Direct text messaging, descending message stream, cyan/white bubbles, and retryable sending.
- Moments text feed with likes.
- Calls page with recent-call mock data and explicit "Calls coming soon" actions.
- Profile editing, local profile-photo path, saved app preferences, password reset, account deletion, About and Go Pro dialog.

## Firestore schema

- `users/{uid}`: `uid, username, displayName, bio, email, photoUrl, createdAt`
- `chats/{chatId}`: `members, usernames, lastMessage, lastMessageAt, createdAt`
- `chats/{chatId}/messages/{messageId}`: `senderId, text, originalText, createdAt, isRead`
- `moments/{momentId}`: `userId, username, text, type, createdAt, likes`
- `users/{uid}/settings/preferences`: private preference document.

The additional `usernames/{lowercaseUsername}` reservation document is used to enforce username uniqueness with a Firestore transaction. It does not require a server function.

## Setup and deployment

1. Enable Email/Password in Firebase Authentication.
2. Confirm the Firestore database exists in project `dejavu-94bc5`.
3. Confirm the Android app is registered as `com.dejavu.chat` and keep the matching `google-services.json` at repository root.
4. Review `firestore.rules` and publish them:
   `firebase deploy --only firestore:rules,firestore:indexes`
5. Run `flutter pub get`, then `flutter run`.

## Important limitations

- Profile photos are stored as a local device path as requested. A local path is not a remotely hosted image and will not display on another device.
- Moments currently post text. The schema retains the requested `type: text|image` field; image hosting is intentionally not implemented because Firebase Storage is excluded.
- Calls are UI-only mock history. Voice/video calling is not implemented in this Spark-only scope.
- Translation preferences are saved, but no translation provider is connected.
- The read-receipt preference is saved, but currently opening a conversation marks incoming messages read regardless of that preference. Typing indicators are saved as a preference but are not yet implemented.
- Firestore's signed-in user-profile read rule permits authenticated users to read profile documents, including the email field, because that read policy was explicitly requested. Consider separating private email data before a public production launch.

## Build

GitHub Actions generates the Android scaffold, restores only the Spark-plan app entry points, runs Flutter analysis, and builds a release APK. A successful CI build confirms compilation, not multi-device runtime behaviour.
