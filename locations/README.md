# Adding a beach: the double-checked steps

Every beach goes through the same steps. A computer does steps 1 to 7 every hour in GitHub's cloud (`.github/workflows/locations.yml`);
people do 8 and 9. Progress: https://tidalcompass.github.io/tidal-compass-deal/locations/

| Step | What is checked | Pass | Needs a look | Stop |
|---|---|---|---|---|
| 1 Beach and facing | Position and the way it faces, from the coastline close in and over 2km | within 30° | more, or a tucked-in beach | no beach found |
| 2 Model reach | Distance to the Met Office model's nearest sea cell | up to 3km | up to 6km | further |
| 3 Stream | Runs along the beach; regular; turns cleanly. Under 0.3kn = no streams shown | 35° / 80% / clean | 60° / 60% | worse |
| 4 High water | Model v the nearest measured tide gauge, and v published high water for the beach | 15 min | 30 min | more |
| 5 Season | Slack water against high water, repeated half a year earlier | 15 min | 30 min | more |
| 6 Next door | Slack water at the two nearest cells | 30 min | more | |
| 7 Slack water cross-check | Met Office turns v two other models, published guides, measured currents and local knowledge | 2 agree within 30 min on both turns, and 1 is not a model | fewer, or local knowledge differs | a guide, measurement or local person is over 60 min out |
| 8 Local knowledge | William or a local coach confirms facing, beach description and slack water | | | |
| 9 Into the app | Added to `BEACHES` in `app.js` WITH its map strip (coastline, beaches, piers and landmarks from Overture Maps; William, 23 Dec 2026: every 3D forecast must have its map), tested on a phone screen, then live. No beach goes live without a map | | | |

Pass marks are a first draft for William to agree. All tide work uses the last 28 days with the weather taken out, so the times are calm-weather times;
wind can move slack water by up to an hour. The model cell is offshore: close in, the stream can turn earlier.
The cell must also be in front of the beach: the nearest one can be on the other side of a spit or headland (Fortuneswell's was in Portland Harbour,
not off Chesil, until 31 Dec 2026). If it isn't, give the beach a `stream_at` point in queue.json and use that cell.

## Files
- `queue.json`: the beaches, in order. Change the order or add one here.
- `evidence.json`: published guides, local knowledge and William's sign-offs, each with its source. Changing a beach here checks it again next hour.
  Add facts in our own words with a link. Never copy Admiralty tables, atlases or chart diamonds in: they need a UKHO licence.
- `check.py` (the steps), `tides.py` (data and tide maths), `test_tides.py` (tests the maths on a made-up tide with known answers).
- Results: `results/` on the `location-checks` branch. Beaches are checked again every 30 days.

## Sources
Generated using E.U. Copernicus Marine Service Information (Met Office North-West Shelf, Iberia-Biscay-Ireland and global tide currents).
Environment Agency real-time tide gauge data (Open Government Licence v3.0). Irish National Tide Gauge Network data, Marine Institute, Ireland (CC BY 4.0). Beach positions © OpenStreetMap contributors (ODbL), via Overture Maps.
