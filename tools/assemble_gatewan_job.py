#!/usr/bin/env python3
"""Reassemble the exact UTF-8 job dataset from its repository segments."""
from __future__ import annotations
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
DATA_DIR = ROOT / "data"
OUTPUT = DATA_DIR / "gatewan_job.json"
CHECKSUM = DATA_DIR / "gatewan_job.json.sha256"
PART_RE = re.compile(r"^gatewan_job\.json\.part-(\d{2})$")

def main() -> None:
    parts = []
    for path in DATA_DIR.iterdir():
        match = PART_RE.match(path.name)
        if match:
            parts.append((int(match.group(1)), path))
    parts.sort(key=lambda item: item[0])
    if not parts:
        if OUTPUT.exists():
            print(f"Dataset already present: {OUTPUT}")
            return
        raise SystemExit("ERROR: dataset segments were not found")

    numbers = [number for number, _ in parts]
    expected = list(range(1, len(parts) + 1))
    if numbers != expected:
        raise SystemExit(f"ERROR: missing or misordered dataset segments: {numbers}")

    payload = b"".join(path.read_bytes() for _, path in parts)
    expected_hash = CHECKSUM.read_text(encoding="ascii").strip().split()[0]
    actual_hash = hashlib.sha256(payload).hexdigest()
    if actual_hash != expected_hash:
        raise SystemExit(f"ERROR: dataset SHA-256 mismatch: expected {expected_hash}, got {actual_hash}")

    try:
        data = json.loads(payload)
    except Exception as exc:
        raise SystemExit(f"ERROR: assembled dataset is not valid JSON: {exc}") from exc

    if len(data.get("countries", [])) != 195:
        raise SystemExit("ERROR: assembled dataset does not contain 195 countries")
    if len(data.get("education_statuses", [])) != 3 or len(data.get("employment_statuses", [])) != 2:
        raise SystemExit("ERROR: independent registration statuses are missing")

    OUTPUT.write_bytes(payload)
    print(f"OK: assembled {len(parts)} segments ({len(payload)} bytes); SHA-256 verified")

if __name__ == "__main__":
    main()
