# Kit Store brands

`brands.json` is the list, one line per brand. To add, change or remove a brand, edit its line.
`acts` says which tabs a brand appears under. `beach` is the Beach Life tab, which exists only in the Kit Store.

`cats` says which categories a brand sits under in each tab, for example `"surf": ["Boards", "Wetsuits"]`. A name must match
`KIT_CATS` in `app.js`, which also sets the order. Every tab a brand is in needs at least one category.

Each brand has a profile page made from its line: `what`, `from` (where the brand is from) and `uk` (how it's
sold here, for brands from elsewhere). `from` and `uk` can be left out when not known. Facts only, taken from the kit brand sheet.

`about` is a short description in our own words, from facts on the brand's own website. `price` is 1 (budget) to 4 (premium),
from the brand's real prices next to similar kit. Leave either out when it isn't known.

Shown to everyone since 24 December 2026. To hide the list again, set `KIT_LIVE` to `false` in `app.js`. No brand here has agreed to or paid for a listing, so none may have `"featured": true`.

No logos: each brand's name is written in Tidal Compass colours (`.kit-name` in `style.css`), never in the brand's own
style. Don't add a logo without the brand's written permission. The names are trademarks of their owners.

The app counts how often each profile is opened and each shop link tapped (`countKit` in `app.js`), by brand `name`. The counts
go through a Google Form to the Google Sheet "Kit Store taps". Renaming a brand here starts a new count under the new name.
