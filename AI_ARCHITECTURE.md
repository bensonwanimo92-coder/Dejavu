# Ask Wanimoo AI inside Dejavu

## Product direction

Dejavu will integrate the existing **Ask Wanimoo AI** project from
[bensonwanimo92-coder/Bot.py](https://github.com/bensonwanimo92-coder/Bot.py),
branch `ask-wanimoo-ai`. Ask Benson is the in-app planning assistant identity;
the underlying project-owned model and training code remain Ask Wanimoo.

## Actual model baseline

The existing Colab notebook trains a project-owned PyTorch decoder-only
Transformer from random initialization. Its current starter configuration is
small (259-token byte vocabulary, 128-token context, 128 hidden dimensions,
4 attention heads and 2 layers). The starter curriculum and 300-step run are
pipeline smoke tests, not evidence of useful coding or planning ability.
Do not silently replace this project with a hosted chatbot or a different
pretrained model.

## Integration architecture

1. **Dejavu data:** Firebase remains the source of truth for each user's
   future plans.
2. **Private export:** the authenticated callable
   `exportAskWanimooPlans` reads only the caller's
   `users/{uid}/futurePlans` records after explicit confirmation. It excludes
   location, document IDs, account identifiers and private messages.
3. **Colab preparation:** the existing Ask Wanimoo notebook can accept the
   owner's export and use `model/dejavu_data.py` to produce train and
   validation JSONL compatible with the existing byte-level trainer.
4. **Training:** keep checkpoints in the owner's Google Drive. Never commit
   private exports, checkpoints or model artifacts to either GitHub repository.
5. **Serving:** the trained checkpoint still needs a secure, persistent
   inference service. Colab is the training environment, not a reliable
   production server. The current `askBenson` callable remains a placeholder
   until that service is deployed and tested.

## Privacy boundary

The export is an explicit owner action and is intended for that owner's
private training run. Do not mix it into a shared model or another user's
context. Keep raw exports in private Drive storage, restrict sharing, and
delete the export when no longer needed. The callable does not start training
or persist a copy on the server.

For live answers, retrieve current owner-scoped plans at inference time rather
than relying on stale facts memorized in model weights. The present export is
a training bridge; live retrieval is a separate integration step.

## Quality and limitations

The existing model is a tiny from-scratch research baseline. Its current
context length and capacity are far below what is needed for dependable
multi-step planning, code generation or house design. App-data fine-tuning
cannot compensate for an insufficient base model or a very small dataset.
Keep a held-out set, evaluate factual grounding, arithmetic, privacy and
generation quality, and report exact checkpoint and metrics before promoting it.

## Future roadmap

- Improve the existing tokenizer, context length, model scale and training data
  based on measured Colab GPU limits.
- Add curated, licensed coding and planning examples with provenance.
- Add secure live context retrieval for the signed-in user.
- Add Wikipedia only after licensing, filtering, attribution and deduplication.
- Build house-plan output with structured requirements and deterministic
  geometry validation, exporting editable SVG/DXF/PDF; require professional
  review before construction.
