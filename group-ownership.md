# Group ownership transfer

The callable `transferGroupOwnership` transfers the owner field on the authoritative conversation and group documents in a transaction.

- Caller must be the current owner.
- Recipient must already be a member.
- Caller cannot transfer to themselves.
- Both documents update atomically.
- This does not change membership.

UI, deployment, App Check enforcement and tests remain outstanding. Admin role hierarchy and audit history are planned separately.
