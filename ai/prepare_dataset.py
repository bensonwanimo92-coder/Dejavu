#!/usr/bin/env python3
"""Validate, sanitize, deduplicate and split approved Ask Benson JSONL examples.

Input is JSONL with objects containing: instruction, input (optional), output,
source (optional), and consent (must be true). This script intentionally does
not export Firebase data or infer consent. Export must be an explicit,
owner-authorized step performed separately.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import random
import re
from pathlib import Path
from typing import Any

SECRET_PATTERNS = [
    re.compile(r"(?i)(api[_-]?key|access[_-]?token|password|secret)\s*[:=]\s*\S+"),
    re.compile(r"\bAIza[0-9A-Za-z_-]{30,}\b"),
    re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    re.compile(r"\b\d{10,}\b"),
]
EMAIL = re.compile(r"\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b", re.I)


def sanitize(value: str) -> str:
    value = EMAIL.sub("[EMAIL_REDACTED]", value)
    for pattern in SECRET_PATTERNS:
        value = pattern.sub("[SECRET_REDACTED]", value)
    return value.strip()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()

    rows: list[dict[str, str]] = []
    seen: set[str] = set()
    rejected = 0
    for line_no, line in enumerate(args.input.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip():
            continue
        try:
            item: dict[str, Any] = json.loads(line)
        except json.JSONDecodeError as exc:
            raise SystemExit(f"Invalid JSON on line {line_no}: {exc}") from exc
        if item.get("consent") is not True:
            rejected += 1
            continue
        instruction = sanitize(str(item.get("instruction", "")))
        context = sanitize(str(item.get("input", "")))
        output = sanitize(str(item.get("output", "")))
        if not instruction or not output:
            rejected += 1
            continue
        if "[SECRET_REDACTED]" in instruction + context + output:
            # Secrets are not useful training content; reject rather than retain a fragment.
            rejected += 1
            continue
        row = {"instruction": instruction, "input": context, "output": output}
        digest = hashlib.sha256(
            json.dumps(row, sort_keys=True, ensure_ascii=False).encode("utf-8")
        ).hexdigest()
        if digest in seen:
            continue
        seen.add(digest)
        rows.append(row)

    random.Random(args.seed).shuffle(rows)
    if len(rows) < 3:
        raise SystemExit("Need at least three consented, valid examples for train/validation/test splits.")
    n = len(rows)
    # Keep every split non-empty even for the smallest valid dataset.
    train_end = max(1, min(n - 2, int(n * 0.90)))
    valid_end = max(train_end + 1, min(n - 1, int(n * 0.95)))
    splits = {
        "train.jsonl": rows[:train_end],
        "validation.jsonl": rows[train_end:valid_end],
        "test.jsonl": rows[valid_end:],
    }
    args.output_dir.mkdir(parents=True, exist_ok=True)
    for filename, examples in splits.items():
        path = args.output_dir / filename
        with path.open("w", encoding="utf-8") as handle:
            for example in examples:
                handle.write(json.dumps(example, ensure_ascii=False) + "\n")
    manifest = {\n        "schema_version": 1,
        "input_file": args.input.name,
        "consented_examples": len(rows),
        "rejected_or_unconsented": rejected,
        "deduplicated": True,
        "seed": args.seed,
        "splits": {name: len(examples) for name, examples in splits.items()},
        "note": "Record source/licence and consent evidence outside this manifest before training.",
    }
    (args.output_dir / "manifest.json").write_text(
        json.dumps(manifest, indent=2), encoding="utf-8"
    )
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
