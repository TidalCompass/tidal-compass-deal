# Rising Tide places (the folder keeps its first name, flood)

Where the "Warning Rising Tide" screen can appear: every bay up to 5km across, everywhere with "Bay" in its name, and every
stretch of coast with cliffs, in the UK, Ireland and the Channel Islands (William, 23 Dec 2026; rulebook T5).

- `<floor(lat*2)>_<floor(lon*2)>.json` = one half-degree square. Each entry is one stretch of shoreline (the high water
  line) as `[lat, lon, dlat, dlon, ...]` in 1/10000 degrees, each point relative to the one before, with the **sea on the left**.
- Bays: mapped as an area = its shoreline; mapped as a single point = the shoreline around that point. Unnamed as "Bay"
  (lochs, firths, harbours) and wider than 5km = left out.
- "Bay" in the name (William's rule): bays from OpenStreetMap and OS Open Names up to 50km wide, and towns and villages such
  as Herne Bay. Wider ones are left out because they are whole coastlines: Cardigan Bay, Caernarfon Bay, Liverpool Bay, Lyme Bay,
  Sussex Bay, Galway Bay. Smaller bays inside those still count.
- Cliffs: shoreline within 150m of a mapped cliff.
- Rebuild: `pip install pyarrow shapely pyproj numpy scipy && python3 build.py` (about a minute).

Data © OpenStreetMap contributors, via Overture Maps. These files are available under the Open Database Licence (ODbL).
Contains OS data © Crown copyright and database right 2026 (OS Open Names, Open Government Licence).
