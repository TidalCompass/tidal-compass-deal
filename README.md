# Tidal Compass · Deal beta (web app)

Tidal Compass 3D Beach Forecast for Deal, Kent: tidal streams, wind, swell and tide drawn together, as seen from the beach.
A beta for local testers, ported from the "3D Sea Forecast" widget. Static site: no server, no keys.

## Data
- Tide and tidal streams: Met Office North-West Shelf 1.5 km model (zos, vo) at 51.216 N 1.424 E,
  via the public Copernicus Marine WMTS. Generated using E.U. Copernicus Marine Service Information.
  Stream direction and turns follow William's Deal rule (N from HW-2h to HW+4.5h, else S); strength from the model.
- Swell, wind, weather, water temperature, and 15 days of sea level for the tidal coefficient: Open-Meteo (CC BY 4.0).
  The free tier is for non-commercial use; a paid app needs an Open-Meteo commercial plan.
- Each phone fetches the data itself and caches it for 30 minutes.

## Files
`index.html`, `style.css`, `app.js` (all logic), `manifest.webmanifest` and icons for Add to Home Screen.

Hosted with GitHub Pages from the `main` branch.
