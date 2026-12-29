# Ask Benson AI setup

Ask Benson is a signed-in Dejavu assistant. Its Firebase callable function reads at most 30 records from the signed-in user's `users/{uid}/futurePlans` collection and sends a limited planning context to Gemini 2.5 Flash. It does not write or delete user records.

## Required one-time secret

Create a Gemini API key in Google AI Studio:
https://aistudio.google.com/app/apikey

Add it to Firebase Functions Secret Manager using Firebase CLI:

```bash
firebase functions:secrets:set ASK_BENSON_GEMINI_API_KEY --project dejavu-94bc5
```

Paste the key when prompted. Do not put it in Flutter source, GitHub commits, screenshots, or the APK.

Then deploy the callable function:

```bash
firebase deploy --only functions:askBenson --project dejavu-94bc5
```

The deployment account must have permission to manage Firebase Functions and Secret Manager. Firebase Functions deployment requires the Blaze plan. The first deployment may prompt to enable required Google Cloud APIs.

## Behaviour and limits

- Firebase Authentication is required.
- The backend only reads the caller's own saved plans.
- Message input is limited to 4,000 characters; recent conversation context is limited to eight turns.
- The assistant provides advice and calculations but this first integration is read-only.
- The model is Gemini 2.5 Flash. API usage may incur charges according to the provider's current pricing and quotas.
