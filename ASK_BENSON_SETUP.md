# Ask Benson — current integration status

Ask Benson is being developed as Dejavu's own trained planning and design AI. It is not a Gemini-powered chatbot.

The Flutter chat interface is an early UI prototype. The Firebase callable currently returns a clear not-ready response; it does not send data to an external model.

## What is in the repository

- `AI_ARCHITECTURE.md`: owned-model architecture, data boundaries, training phases and privacy requirements.
- `ai/prepare_dataset.py`: first consent-aware JSONL cleaning, deduplication and split utility.
- `ai/requirements.txt`: initial Python ML dependencies.
- `ai/README.md`: dataset preparation instructions.

## Still to build

1. Explicitly authorized, owner-scoped export of Dejavu planning data.
2. Dataset schema and transformation for projects, plots, planting, budgets and house requirements.
3. Retrieval layer for each user's current private app data.
4. Reproducible LoRA/QLoRA training, checkpointing and evaluation.
5. Owned-model inference service and authenticated Flutter connection.
6. House-plan geometry and editable drawing export.

No AI API key is required from you at this stage. Do not create or share a Gemini key for this project.
