# Ask Wanimoo integration workspace

Dejavu is integrating the existing project-owned Ask Wanimoo model from
[bensonwanimo92-coder/Bot.py](https://github.com/bensonwanimo92-coder/Bot.py),
branch `ask-wanimoo-ai`. The canonical training code is its PyTorch
byte-level Transformer and Google Colab notebook. The Qwen/LoRA files in this
folder are legacy experiments and are not the selected integration path.

## Private Dejavu data flow

1. In Ask Benson, use the download/export icon and confirm that you want to
   prepare a private training export.
2. The authenticated Firebase callable reads only your own
   `users/{uid}/futurePlans` records. It excludes location, document IDs,
   account identifiers and private messages.
3. Paste the copied JSON array into a local file named `dejavu-plans.json`.
4. In the Ask Wanimoo Colab notebook, set `USE_DEJAVU_DATA = True` and upload
   that file when prompted.
5. The notebook runs `python -m model.dejavu_data` and sends its output to the
   existing byte-level trainer. Checkpoints stay in your private Google Drive.

Do not commit the export, generated corpus, checkpoints or model artifacts to
GitHub. This export is for the signed-in owner's private experiment only.
It does not make the model production-ready and it does not automatically
share the data with other users.

## Important limitations

The existing model is a very small research baseline trained from random
initialization. Its starter 300-step curriculum verifies the pipeline; it
does not demonstrate reliable coding or planning. A small app export cannot
teach broad reasoning by itself. Keep held-out plans, run task-level tests,
and inspect validation metrics before promoting any checkpoint.

The Firebase `askBenson` callable still does not generate answers. The
persistent authenticated inference service and live owner-scoped context
retrieval are separate work still required. Colab is for training, not
reliable production inference hosting.

## Existing pipeline utilities

- `prepare_dataset.py`: validates explicitly consented task examples,
  sanitizes, deduplicates and splits them.
- `prepare_app_context.py`: creates a private inference snapshot from an
  already owner-authorized export.
- `tests/`: regression tests for data preparation.
- `PERFORMANCE.md`: latency and serving measurement guidance.

Run tests:

```bash
python3 -m unittest discover -s ai/tests -v
```
