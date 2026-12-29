# Ask Benson training workspace

This folder starts the owned-model data pipeline. It does not yet contain a trained model or an app-data exporter.

## 1. Prepare approved examples

Create a JSONL file where every row contains an explicit `"consent": true`, an `instruction`, an `output`, and optional `input` and `source`. Do not include passwords, tokens, private keys or unnecessary personal identifiers.

Example:

```json
{"consent":true,"instruction":"Estimate the area of a rectangular plot measuring 30 m by 40 m.","input":"","output":"30 × 40 = 1,200 square metres. This is a rectangular area estimate, not a survey of irregular boundaries.","source":"approved planning example"}
```

## 2. Clean and split

```bash
python ai/prepare_dataset.py --input approved_examples.jsonl --output-dir data/processed
```

The script rejects rows without explicit consent, redacts common secret patterns, removes exact duplicates, and writes train/validation/test splits plus a manifest.

## 3. Training

The trainer is intentionally not wired to a model yet. Before training, select and verify a base model's licence, supported languages, context length, hardware requirements and commercial-use terms. Then add a reproducible LoRA/QLoRA trainer and evaluation harness. Do not train on raw Firebase exports.


## 4. Train an owned adapter

First verify the base model's licence, architecture and memory requirements. Then prepare a dataset as above and run on a CUDA GPU:

```bash
pip install -r ai/requirements.txt
python ai/train_lora.py --model YOUR_VERIFIED_MODEL_ID --data-dir data/processed --output-dir runs/ask-benson-v1 --qlora --resume
```

Omit `--qlora` for ordinary LoRA. `--resume` continues from the latest saved checkpoint when one exists. The trainer writes an adapter, tokenizer, training state and manifest. Some model families use different LoRA target-module names; inspect the selected model before training and adjust `targets` in the trainer if needed. Never run against an unreviewed model licence or unconsented dataset.

## 5. Fast-response strategy

See [PERFORMANCE.md](PERFORMANCE.md). The serving process should stay warm, use bounded context, retrieve only relevant owner-scoped app records, cache deterministic calculations and common answers, and stream generated tokens. Measure time-to-first-token and tokens/second separately. A fast cached answer and a full reasoning response have different latency targets.


## Private app context versus model training

Dejavu's current planner stores records under the signed-in user's
`users/{uid}/futurePlans` collection. Use `prepare_app_context.py` to convert
an owner-authorized JSON export of those records into a compact, private
inference snapshot:

```bash
python ai/prepare_app_context.py --input my_future_plans.json --output private_context.json
```

Plot locations are excluded by default. Add `--include-location` only when
the owner wants location details included. Keep this output in an owner-isolated
storage area; never commit it, put it in a shared dataset, or send it to another
user's model context.

**Raw private plans should not be baked into shared model weights.** Ask Benson
should retrieve the current signed-in owner's plans at answer time, so edits
are reflected immediately and data remains isolated. Training should use
explicitly consented, minimized examples of planning tasks and corrections,
with personal facts removed. The context builder is a local preprocessing
utility; it is not yet a live Firebase exporter or deployed retrieval service.


## Run pipeline tests

```bash
python3 -m unittest discover -s ai/tests -v
```

These tests verify the smallest dataset split, rejection of unconsented examples,
PII redaction, and default exclusion of plot location from private context.
The Android GitHub Actions workflow runs these tests before Dart analysis.
