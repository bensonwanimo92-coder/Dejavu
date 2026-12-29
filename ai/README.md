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
