# Security and privacy architecture checklist

- Never expose complete user documents to public username discovery. Use a server-mediated exact username lookup with rate limits, App Check and a minimal public profile response.
- Username uniqueness must be reserved transactionally by backend code; client-only checks are race-prone.
- Separate public profile, private account settings, device/key records and chat membership documents.
- Validate message schema, payload size, immutable sender/conversation IDs, and permitted state transitions in security rules/backend.
- Do not trust client timestamps, delivery states or membership changes.
- Membership changes, blocking and group-admin actions need explicit backend policy.
- Add Firebase App Check, abuse/rate-limit protections and account deletion/data export workflows.
- E2EE is a release blocker for sensitive claims. Adopt a reviewed protocol/library, authenticated key exchange, device verification, key rotation and recovery design; do not create custom cryptography.
- Protect notification payloads and avoid revealing message content on lock screens by default where possible.
- Threat-model account takeover, malicious links, spam, impersonation, metadata exposure and compromised devices.

## Direct-chat creation scaffold

A `ConversationService` now generates deterministic sorted-UID direct conversation IDs, checks an existing conversation's two-member set before reuse, and writes conversation and per-user chat index entries. This is a client-side scaffold only: direct conversation creation, username resolution, member validation, and index writes need server/rules enforcement to prevent forged requests and races. The deterministic UID scheme is not suitable for group IDs; groups will use generated identifiers.

## Milestone 0.9: profile and username backend scaffolding
- Added callable function source for normalized username reservation and lookup.
- Reservation uses a Firestore transaction; a reservation is not released/renamed yet.
- Username lookup returns only a UID and normalized username, not the full user document.
- Profile documents are private to their owner under the current rules.
- Added client ProfileService for profile save, reservation and lookup.
- Function App Check enforcement is currently disabled pending App Check configuration; this is a pre-release security task.
- These rules/functions are scaffolding and require review and tests before deployment.

## Block-list groundwork
- Added client `BlockService` block/unblock/list operations.
- Direct conversation creation and message creation rules check block records on either side.
- This behavior is not yet tested against Firestore Rules Emulator; blocking an existing conversation does not yet revoke historical access or trigger conversation cleanup.

## Group membership extension
- Group member addition is a server callable restricted to the current group owner.
- The callable checks blocking in both directions and group capacity, then atomically updates the group, conversation membership and new member chat index.
- This is not yet a complete group lifecycle: ownership transfer, admin roles, removal, leave, invite links and member notifications are still outstanding.

## Review pass — Nov 29, 2026 (source-only, not emulator-verified)

- **High-priority release hardening:** Callable functions currently set `enforceAppCheck: false`; configure App Check and abuse/rate limiting before production deployment.
- **Direct-chat rule/client mismatch risk:** the client writes per-user chat-index documents and direct conversations, but the current direct-conversation rule accepts only two-member `direct` records. Test transaction/rule behavior with the Firestore Rules Emulator, including existing conversations and block changes.
- **Group actions are backend-trusted:** Admin SDK writes bypass Firestore rules as expected; review each callable's membership/owner checks and validate all input before deploying.
- **Username-change notifications are not fully reliable at scale:** change notification fan-out currently fetches up to 200 contacts in one query/batch. Pagination, rate limits and retry-safe fan-out are needed for larger contact lists.
- **Quick-add invite lifecycle:** tokens are random and one-use/expiring in transactional redemption, but invite creation and redemption require rate limiting, App Check, abuse monitoring and tests.
- **Media upload is not a completed messaging feature:** upload rules constrain size/path/content-type declarations, but MIME spoofing, metadata-message integration, scanning, cleanup and download-on-demand remain release tasks.
- **Encryption:** current messaging must not be described as end-to-end encrypted; a reviewed protocol and key/device lifecycle are still absent.
- This review is static source inspection only. No Firebase emulator, Android build or live deployment has been executed in this environment.
