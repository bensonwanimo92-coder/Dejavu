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
