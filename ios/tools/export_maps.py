#!/usr/bin/env python3
"""Copies the beach list (ios/App/Beaches.json) and each beach's map (coast, beaches, pier, landmarks) from the web app's BEACHES table into ios/App/Maps.json,
so the iPhone app shows exactly the same map with every 3D forecast (William, 23 Dec 2026: every 3D forecast has its map).

Run from the repo root after a map changes in app.js:  python3 ios/tools/export_maps.py
Map data: OpenStreetMap contributors (ODbL), via Overture Maps.
"""
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
src = (Path(sys.argv[1]) if len(sys.argv) > 1 else root / "app.js").read_text()
start = src.index("const BEACHES = {")
dec = json.JSONDecoder()
maps = {}
for m in re.finditer(r'key: "([\w-]+)"', src[start:]):
    key = m.group(1)
    at = start + m.end()
    nxt = src.find('key: "', at)
    j = src.find("map: {", at)
    if j < 0 or (0 <= nxt < j):
        print(f"{key}: no map yet", file=sys.stderr)
        continue
    obj, _ = dec.raw_decode(src, j + len("map: "))
    maps[key] = {k: obj[k] for k in ("w", "up", "d", "b", "pier", "lm") if k in obj}
# The beach list too (key, name, label, position), for opening on the beach nearest the phone (web NEAR, v=226).
beaches = []
for m in re.finditer(r'\n  "?([\w-]+)"?: \{ key: "([\w-]+)", name: "([^"]+)",.*?label: "([^"]+)",.*?lat: ([-\d.]+), lon: ([-\d.]+)', src[start:src.index("\n};", start)]):
    beaches.append({"key": m.group(2), "name": m.group(3), "label": m.group(4), "lat": float(m.group(5)), "lon": float(m.group(6))})
(root / "ios/App/Beaches.json").write_text(json.dumps(beaches, ensure_ascii=False, indent=0))
print(f"{len(beaches)} beaches -> ios/App/Beaches.json")
out = root / "ios/App/Maps.json"
out.write_text(json.dumps(maps, ensure_ascii=False, separators=(",", ":")))
print(f"{', '.join(maps)} -> {out.relative_to(root)} ({out.stat().st_size // 1024} KB)")
