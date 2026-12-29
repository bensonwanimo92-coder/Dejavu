# Ask Benson / Ask Wanimoo — integration and training

Ask Benson is the in-app identity for the existing project-owned **Ask Wanimoo AI** model in [Bot.py](https://github.com/bensonwanimo92-coder/Bot.py/tree/ask-wanimoo-ai). It is not a Gemini or third-party chatbot.

## Implemented in this branch

- The Flutter screen has an explicit private-data export action.
- `exportAskWanimooPlans` requires Firebase authentication and explicit confirmation, reads only the signed-in owner's `users/{uid}/futurePlans`, and exports a limited set of planning fields. It excludes document IDs, account IDs, structured location and private messages. Exports are capped at 500 plans and the app warns when capped.
- The app copies the JSON array to the clipboard. Review free-text descriptions for private details before uploading.
- The Ask Wanimoo Colab notebook accepts `dejavu-plans.json`, sanitizes common contact/secret patterns, splits by whole plan, blends the private records with the reviewed Python fundamentals curriculum, and writes owner-specific, dataset-fingerprinted checkpoints to Google Drive.
- CI checks the data pipeline, Firebase Functions build, Flutter analysis and Android release build.

## Required activation steps

1. Wait for the latest GitHub Actions checks on `rebuild/property-development-platform` to pass.
2. Run the manual **Deploy De~javu Firebase backend** workflow on that branch. It deploys Firestore rules/indexes and `exportAskWanimooPlans`. It requires the existing `FIREBASE_SERVICE_ACCOUNT` GitHub secret. No service-account key should be pasted into chat or committed.
3. Install the newly built Dejavu APK and sign in to the account that owns the plans.
4. Open Ask Benson and use **Prepare private AI training export**. Review the descriptions first. The JSON array is copied to the clipboard.
5. Open the [Ask Wanimoo Colab notebook](https://colab.research.google.com/github/bensonwanimo92-coder/Bot.py/blob/ask-wanimoo-ai/notebooks/ask-wanimoo-colab.ipynb). Run the setup cells, set `USE_DEJAVU_DATA = True`, and upload a file named `dejavu-plans.json` containing the copied JSON array.
6. Run the training cell and assessment cell. Check the reported train/validation losses and saved checkpoint step. The private checkpoint stays in the owner's Google Drive; do not upload it to GitHub or share it.

## Important limitations

- The current from-scratch Transformer is a tiny research baseline (259 byte-level tokens, 128-token context, 128 hidden dimensions, 4 heads, 2 layers). The 300-step starter run is only a pipeline check. The private-data Colab path targets 1,200 steps, but that is still an experiment, not evidence of reliable planning or coding ability.
- The actual owner export and GPU training have not happened automatically. They require the app export and a Colab session with GPU access.
- The `askBenson` callable remains intentionally unavailable until the trained checkpoint has been evaluated and a secure, persistent inference service is implemented and deployed. Colab is not production hosting.
- Current plans should be retrieved at inference time from the signed-in owner's records; private plan data must never be merged into shared weights without separate consent.
