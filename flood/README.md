# Flood Tide places

Where the "Warning Flood Tide" screen can appear: every named bay up to 5km across and every stretch of coast with
cliffs, in the UK, Ireland and the Channel Islands (William, 23 Dec 2026; rulebook T5).

- `<floor(lat*2)>_<floor(lon*2)>.json` = one half-degree square. Each entry is one stretch of shoreline (the high water
  line) as `[lat, lon, dlat, dlon, ...]` in 1/10000 degrees, each point relative to the one before, with the **sea on the left**.
- Bays: mapped as an area = its shoreline; mapped as a single point = the shoreline around that point. Bays wider than
  5km (Cardigan Bay, Liverpool Bay) are left out, because they would flag whole towns.
- Cliffs: shoreline within 150m of a mapped cliff.
- Local knowledge: places the map has no bay or cliff for, listed in `LOCAL` in `build.py` (Sandwich Bay, Kent).
- Rebuild: `pip install pyarrow shapely pyproj numpy && python3 build.py` (about a minute).

Data © OpenStreetMap contributors, via Overture Maps. These files are available under the Open Database Licence (ODbL).
