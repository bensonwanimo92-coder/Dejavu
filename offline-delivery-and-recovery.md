# Offline delivery and recovery

Queue records are account-scoped. Stable IDs are reused for retries; sender transactions validate conversation membership. Backoff is capped with jitter. APIs expose conversation-level pending summaries and account-scoped retry reset.

Release gates: integrate visible status UI, classify errors, reconcile existing IDs, and test account-switch isolation, retry timing, idempotency, connectivity and permission failures. Queue retries are not a delivery guarantee.
