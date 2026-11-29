# Media storage groundwork

- Storage path: `conversations/{conversationId}/{uploaderUid}/{opaqueId}`.
- App-side size caps: images 12 MiB, videos 40 MiB, audio 20 MiB, other accepted files 20 MiB.
- Allowed MIME types are restricted; SVG is rejected.
- Storage rules check membership through the Firestore conversation document and require upload ownership.
- Upload service uses an opaque UUID rather than a filename.

Release blockers: deploy and emulator-test Storage rules, verify MIME spoofing and malicious payloads, implement compression/transcoding, download-on-demand, progress/cancellation, metadata messages in Firestore, retention/cleanup, abuse scanning and E2EE. This scaffold does not yet send uploaded media as chat messages.
