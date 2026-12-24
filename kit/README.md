# Kit Store brands

`brands.json` is the list, one line per brand. To add, change or remove a brand, edit its line.
`acts` says which tabs a brand appears under. `beach` is the Beach Life tab, which exists only in the Kit Store.

`"hidden": true` keeps a brand on file without showing it. Since 24 December 2026 only a short first list is
shown. To bring a brand back, take out its `hidden`.

`cats` says which categories a brand sits under in each tab, for example `"surf": ["Boards", "Wetsuits"]`. A name must match
`KIT_CATS` in `app.js`, which also sets the order. Every tab a brand is in needs at least one category.

Each brand has a profile page made from its line: `what`, `from` (where the brand is from) and `uk` (how it's
sold here, for brands from elsewhere). `from` and `uk` can be left out when not known. Facts only, taken from the kit brand sheet.

`about` is a short description in our own words, from facts on the brand's own website. `price` is 1 (budget) to 4 (premium),
from the brand's real prices next to similar kit. Leave either out when it isn't known.

`review` is the "Tidal Compass Review": the main themes of published reviews, good and bad, in our own words. It must not read as if
we tried the kit. Sources and dates are kept in the project files, not shown. Leave it out when there are too few reviews.

`hero`, `logo`, `pics` and `shop` add a brand's logo, photos and products to its profile. They are web addresses of pictures on the
brand's own website. Never save a picture in this repository: it is public and keeps old versions, so it couldn't be fully taken down.
None of the brands has been asked yet (24 December 2026). If one objects, delete those four fields (or set `"hidden": true` to
take the whole brand down). Patagonia, Suunto, Vivobarefoot and Rip Curl ask for written permission first, so they get no pictures.

Every shown brand has its own link: `?brand=` and its name in lower case with hyphens, such as `?brand=mustang-survival`.

Shown to everyone since 24 December 2026. To hide the list again, set `kit` to `false` in `TAB_OPEN` in `app.js`. No brand here has agreed to or paid for a listing, so none may have `"featured": true`.

Each brand's name is written in Tidal Compass colours (`.kit-name` in `style.css`), never in the brand's own style. The names,
logos and pictures belong to their owners.

The app counts how often each profile is opened and each shop link tapped (`countKit` in `app.js`), by brand `name`. The counts
go through a Google Form to the Google Sheet "Kit Store taps". Renaming a brand here starts a new count under the new name.
