# Contact book and identity continuity

## Stable identity
Contacts reference Firebase UID, not username or email. Public username changes must update a profile mapping while the UID remains stable. Client aliases are private fields in the owner's contact document and must never be exposed through profile lookup.

## Contact lifecycle
- Add via QR invite or username search with explicit confirmation.
- Remove is server-mediated and updates both contact indexes according to the product's contact model. Removal must not silently delete chat history.
- Local alias changes are scoped to the current user's contact document.
- Contact list is paginated in the UI; do not download the entire user directory.
- Username-change notice displays previous and current handles, UID continuity and timestamp, with acknowledgement.

## Release gate
The removeContact callable is referenced by the client service but must be implemented and tested before release. Firestore rules must allow only owner-scoped contact alias writes and reads. No global contact enumeration. Rate-limit username lookup and QR redemption; enforce App Check after setup.
