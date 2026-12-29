# Ask Benson — owned AI architecture

## Product goal

Ask Benson is Dejavu's own evolving planning and design intelligence. It must not depend on a hosted third-party chatbot API as its core reasoning engine. The project owns its training pipeline, curated datasets, adapter/model checkpoints, evaluations, and deployment interface.

## Architecture

1. **Dejavu data layer** — Firebase remains the source of truth for each user's projects, plots, dimensions, planting plans, budgets, house requirements and approved planning history.
2. **Private user context** — retrieve the signed-in user's current records at inference time. Do not bake raw private records or credentials into shared model weights. This keeps personal information isolated and allows edits to be reflected immediately.
3. **Training corpus** — ingest only data explicitly approved for training. Validate schemas, remove identifiers and secrets, deduplicate, record provenance/licence and split train/validation/test sets.
4. **Owned model** — start with a permissively licensed open-weight base model and train Dejavu-specific LoRA adapters. Store versioned adapters/checkpoints and the exact dataset manifest. Later evaluate merging adapters into a standalone owned checkpoint.
5. **Evaluation loop** — test planning accuracy, arithmetic, groundedness, privacy isolation, safety and drawing constraints before promoting a checkpoint.
6. **House-design engine** — use structured requirements and geometry constraints to generate room schedules, dimensioned 2D layouts and editable SVG/DXF/PDF outputs. A visual model may later help render concepts, but it must not replace dimensionally valid geometry.

## Why app data is not all placed directly into model weights

Live personal records change and may be private. The assistant should retrieve the user's own current data securely when answering. Approved, anonymized examples can train the model's planning skills; raw private records should remain in the user's protected data store unless the user explicitly opts into a defined training use.

## Training phases

- Phase A: app-domain data schema, secure export, cleaning, deduplication and evaluation set.
- Phase B: small open-weight model adapter fine-tuning on curated Dejavu examples.
- Phase C: improve with user-approved corrections and hard cases; retain checkpoints and dataset lineage.
- Phase D: add a licensed Wikipedia dump after language filtering, deduplication, quality filtering and licence/provenance review. Wikipedia adds broad factual knowledge; it does not by itself teach reliable planning.
- Phase E: add structured house-layout generation, geometry validation and drawing export.
- Phase F: benchmark larger models and hardware before scaling.

## Initial model strategy

Use a configurable open-weight model and train LoRA/QLoRA adapters first. This is practical on a rented GPU or Colab-class GPU and gives us control of the trained adapter. Training a competitive general-purpose reasoning model from random initial weights would require far more data and compute; it can be a separate research track, not a blocker to building Ask Benson.

## Privacy and security requirements

- Authenticate every app-context request and enforce owner-scoped access.
- Training export must be opt-in, auditable and revocable for future datasets.
- Exclude passwords, API keys, tokens, phone/email identifiers and private messages by default.
- Do not mix one user's private data into another user's context.
- Keep model provider credentials out of Android and source control.
- Keep an immutable manifest for every dataset/model version and support deletion from future training runs.

## Current implementation boundary

The existing Gemini callable prototype is not the target architecture and must not be treated as the production AI. The current Flutter screen is only a user interface prototype. The owned-model inference service, training-data export, model checkpoints and verified house-drawing engine remain to be implemented.
