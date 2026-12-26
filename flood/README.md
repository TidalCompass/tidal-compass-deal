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

# Storm Surge (called Flood Tide until 26 Dec 2026): surge.json

Live for everyone since 24 Dec 2026 (v=208, William): `?surge=0` turns it off on a phone, `?surge=1` back on, `?surge=test` shows an example.
For the UK beaches only. The "Warning Storm Surge" screen (William, 24 Dec 2026; rulebook T6) appears for the selected beach when either

1. an Environment Agency **flood warning or severe flood warning** (not a flood alert) is in force in one of the beach's `areas`, or
2. from 3 hours before high water to 2 hours after, **all four** line up: high water at or above `tide`, air pressure under 1000mb at some
   point in the 3 hours before, waves at or above `wave`, and an average of 11kn or more of wind straight onto the shore.

- `tide` = the high water (m above mean sea, Open-Meteo sea level) that 1 predicted high water in 10 beats; `wave` = the typical wave height (m,
  Met Office) that 1 hour in 10 beats; `areas` = Environment Agency coastal and tidal flood warning areas within 6km (England only).
- Tested on 10 English beaches, 2015 to September 2026, with ERA5 weather and waves against every coastal flood alert and warning. The combination comes
  up about 1 day a year per beach; 54% of those days had an official alert or warning out; it catches only 16% of the official warning days, so the
  official warning leads. With "extremely low" pressure (under 980mb) and the top 5% of tides it never fired. Any strong spring tide alone would
  be 26 days a year. At Deal, floods mostly come with an offshore wind (a surge down the North Sea), which the combination can't see.
- Wales, Scotland, Northern Ireland, Ireland and the US: no official warnings in the app yet (key, permission or data still needed).
- Rebuild: `pip install numpy utide shapely && python3 surge.py`, a few minutes, whenever a beach is added.

Uses Environment Agency flood and river level data from the real-time data API (Beta), Open Government Licence v3.
