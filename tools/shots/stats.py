#!/usr/bin/env python3
"""Write reports/shots/stats.json from PNG screenshots. SPEC.md 16.3."""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "reports" / "shots"


def analyse(path: Path) -> dict:
    img = Image.open(path).convert("RGB")
    raw = img.tobytes()
    pixels = [(raw[i], raw[i + 1], raw[i + 2]) for i in range(0, len(raw), 3)]
    n = max(len(pixels), 1)
    clipped = sum(1 for r, g, b in pixels if r >= 250 and g >= 250 and b >= 250) / n
    dark = sum(1 for r, g, b in pixels if r <= 12 and g <= 12 and b <= 12) / n
    reduced = {(r >> 4, g >> 4, b >> 4) for r, g, b in pixels}
    return {
        "clipped": round(clipped, 5),
        "dark": round(dark, 5),
        "colors": len(reduced),
        "width": img.size[0],
        "height": img.size[1],
    }


def main() -> int:
    SHOTS.mkdir(parents=True, exist_ok=True)
    stats = {}
    for path in sorted(SHOTS.glob("*.png")):
        stats[path.name] = analyse(path)
    out = SHOTS / "stats.json"
    out.write_text(json.dumps(stats, indent=2) + "\n")
    print(f"wrote {out} ({len(stats)} pictures)")
    if not stats:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
