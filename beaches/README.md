# Beaches in their own files

Each beach added since 24 December 2026 is one small file here, `<key>.js`, which sets `window.TC_ENTRY`. The beach's own page
(`tidalcompass.github.io/tidal-compass-<key>/`) loads only that file, before `app.js`, so the number of beaches doesn't slow the opening.
`list.js` is every beach in the app, clockwise round each island (key, label, position), for the finder and the nearest beach.
The finder's Country or region lists come from the label: last part = country, the part before it = region. A new Scottish, Welsh or Northern Irish county must be added to `NATIONS` in app.js, or it shows under England.
The first 17 beaches are still in `app.js`.
`also.json` is other well-known names for beaches in the list, used only by the search (web and iPhone app). A name goes under the nearest beach in the list, within about 2.5km; the places in Great Britain were checked against OS Open Names.
`map.js` (and `map-na.js` for the hidden US and Canada) is the land and town names for the finder's Map of beaches, built by `locations/finder-map/build.py`. The dots come from `list.js`, so a new beach appears by itself.

What an entry holds, beyond the fields explained in `app.js`:

- `clock`: hours after high water when the stream turns to your left, and to your right, looking out to sea. The average of the sources that
  agree to within 30 minutes of their middle value; a local answer wins. Without it, the Met Office model's own turns are used (beaches with
  a double high water, from Hayling Island to Portland).
  On 28 December 2026 William agreed 40 more, where the forecast models are up to an hour apart, or a published guide, study or old sailing
  guide backs them to within about an hour. Their `slackNote` says which. Margate and Bamburgh (in `app.js`) are two of them.
- `tide`: `[minutes, size]`, how much later the real tide runs than the model and how big it is against the model's, from the measured tide
  gauges either side (28 days). `cd` puts the level above chart datum, from the same gauges: tested by leaving each gauge out in turn, it was
  0.17m out on average.
- `streamsUnsure`: there is a stream but its times aren't confirmed, so the app says so and shows no direction or slack water time.

Maps are drawn from OpenStreetMap data (ODbL) via Overture Maps. Don't edit the files by hand: they are rebuilt from the checks.
Exceptions to put back after a rebuild: the 40 beaches above (their `clock` and `slackNote`) and Portrush and Donaghadee (streams hidden, an eddy runs along the shore), the sea points (`cell`) of Fortuneswell, Plémont, Dovercourt, Elly Bay, Traigh Shiar, Weymouth, Porthcawl, Druridge Bay, Clogherhead, Minehead, Rhossili, Corblets Bay, Barley Cove, Scarista, Magheramore, Galway and Brightlingsea, and Weymouth (`localNone`: no streams, local knowledge says they are negligible, whatever the models show).

## US and Canadian beaches

`country: "US"` or `"CA"` picks the North American settings in `app.js` (without it, the UK and Ireland ones). They are built by
`locations/north-america/build.py` and hidden until insurance there is confirmed: they are in `list-na.js`, not `list.js`, and the app loads that
list only when `NA_LIVE` is true in `app.js`, or on a phone that has opened the app with `?na=1`. Extra fields:

- `units`: `"imperial"` shows feet, °F, miles, and mph beside the knots. Only what's shown changes; the rules stay in metric.
- `noaa` and `station`: the NOAA tide station. About half give only high and low water, so the app draws the curve between them.
- `harm` and `level` (Canada): the tide, worked out on the phone from a measured gauge's constants (TICON-4, CC BY 4.0), made by
  `locations/north-america/harm.mjs`. Good to 3cm until the end of 2028: make them again before then. The official Canadian tide service's
  licence doesn't allow use in a paid app, so its data isn't used. For US beaches `level` is mean sea level above MLLW, for the fallback.
- `tides`: `"once"` (Gulf of Mexico, one tide a day) or `"uneven"` (one high much higher than the other) changes the wording.
- `almostNone` or `streamsUnsure`: no stream times are shown at any of these beaches, because only one model covers them.

To open them: make each beach's own page, set `NA_LIVE` to true, and take `hidden` out of the files.
