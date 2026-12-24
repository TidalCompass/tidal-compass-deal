# Beaches in their own files

Each beach added since 24 December 2026 is one small file here, `<key>.js`, which sets `window.TC_ENTRY`. The beach's own page
(`tidalcompass.github.io/tidal-compass-<key>/`) loads only that file, before `app.js`, so the number of beaches doesn't slow the opening.
`list.js` is every beach in the app, clockwise round each island (key, label, position), for the finder and the nearest beach.
The first 17 beaches are still in `app.js`.

What an entry holds, beyond the fields explained in `app.js`:

- `clock`: hours after high water when the stream turns to your left, and to your right, looking out to sea. The average of the sources that
  agree to within 30 minutes of their middle value; a local answer wins. Without it, the Met Office model's own turns are used (beaches with
  a double high water, from Hayling Island to Portland).
- `tide`: `[minutes, size]`, how much later the real tide runs than the model and how big it is against the model's, from the measured tide
  gauges either side (28 days). `cd` puts the level above chart datum, from the same gauges: tested by leaving each gauge out in turn, it was
  0.17m out on average.
- `streamsUnsure`: there is a stream but its times aren't confirmed, so the app says so and shows no direction or slack water time.

Maps are drawn from OpenStreetMap data (ODbL) via Overture Maps. Don't edit the files by hand: they are rebuilt from the checks.
