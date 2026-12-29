#!/usr/bin/env python3
"""Build a compact, owner-private Ask Benson context snapshot from exported plans.

Input: a JSON array of futurePlans documents, each with the Firestore document
ID as optional 'id' plus fields from FuturePlannerService. Export the file only
for the signed-in owner. This snapshot is for retrieval/inference, NOT training.
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Any

EMAIL = re.compile(r"\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b", re.I)
SECRET = re.compile(
    r"(?i)(api[_-]?key|access[_-]?token|password|secret)\s*[:=]\s*\S+"
)
PRIVATE_KEY = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")


def clean_text(value: Any, limit: int) -> str:
    if not isinstance(value, str):
        return ""
    value = EMAIL.sub("[redacted]", value)
    value = SECRET.sub("[redacted]", value)
    value = PRIVATE_KEY.sub("[redacted]", value)
    return value.strip()[:limit]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument(
        "--include-location", action="store_true",
        help="Include plot location in this private inference snapshot",
    )
    args = parser.parse_args()

    raw = json.loads(args.input.read_text(encoding="utf-8"))
    if not isinstance(raw, list):
        raise SystemExit("Input must be a JSON array of futurePlans records.")

    plans: list[dict[str, Any]] = []
    allowed = {"project", "plot", "planting", "house", "reminder"}
    for index, item in enumerate(raw):
        if not isinstance(item, dict):
            raise SystemExit(f"Record {index} is not an object.")
        category = item.get("category", "project")
        if category not in allowed:
            continue
        plan: dict[str, Any] = {
            "title": clean_text(item.get("title"), 100),
            "category": category,
            "description": clean_text(item.get("description"), 1000),
            "status": item.get("status", "planned")
                if item.get("status") in {"planned", "in_progress", "completed"}
                else "planned",
            "progress": max(0, min(100, int(item.get("progress", 0))))
                if isinstance(item.get("progress", 0), (int, float)) else 0,
        }
        if category == "plot":
            for key in ("lengthMetres", "widthMetres", "areaSqMetres"):
                value = item.get(key)
                if isinstance(value, (int, float)) and 0 < value <= 1e10:
                    plan[key] = round(float(value), 3)
            if args.include_location:
                location = clean_text(item.get("location"), 160)
                if location:
                    plan["location"] = location
        if plan["title"]:
            plans.append(plan)

    snapshot = {
        "schema_version": 1,
        "purpose": "private_inference_context_only",
        "record_count": len(plans),
        "plans": plans,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(snapshot, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({"output": str(args.output), "record_count": len(plans),
                      "location_included": args.include_location}, indent=2))


if __name__ == "__main__":
    main()
