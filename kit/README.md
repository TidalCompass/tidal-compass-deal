# Kit Store brands

`brands.json` is the list, one line per brand. To add, change or remove a brand, edit its line.
`acts` says which tabs a brand appears under. `beach` is the Beach Life tab, which exists only in the Kit Store.

`"hidden": true` keeps a brand on file without showing it. Since 24 December 2026 only a short first list is
shown. To bring a brand back, take out its `hidden`. Adding `?drafts=1` to the app's address shows the hidden ones too, to check a page first.

`cats` says which one category a brand sits under in each tab, for example `"surf": "Boards"`: what it's best known for there.
A brand shows only once per tab. The name must match `KIT_CATS` in `app.js`, which also sets the order, with two or three
categories per tab. Every tab a brand is in needs one.

Each brand has a profile page made from its line: `what`, `from` (where the brand is from) and `uk` (how it's
sold here, for brands from elsewhere). `from` and `uk` can be left out when not known. Facts only, taken from the kit brand sheet.

`about` is a short description in our own words, from facts on the brand's own website. `price` is 1 (budget) to 4 (premium),
from the brand's real prices next to similar kit. Leave either out when it isn't known.

There are no reviews on the profiles (William took them off on 24 December 2026).

`hero`, `logo`, `pics` and `shop` add a brand's logo, photos and products to its profile. They are web addresses of pictures on the
brand's own website. Never save a picture in this repository: it is public and keeps old versions, so it couldn't be fully taken down.
`logoDark` puts a white logo on a navy tile, `heroPos` says which part of the main photo to keep in view, and `shopFit` shows whole
products instead of cropping them. Each `shop` item has `img`, `name`, `price` and `url`.

`review` adds the Reviews section at the bottom: `text` (one short quote, word for word), `name` (first name only), `of` (the product),
`score` and `count` (the shop's own average for that product; leave out if not shown) and `url` (the page the review is on). Only from
the brand's own website, never Trustpilot or Google, and nothing by or about a child. No reviews there = no `review`, no section.
None of the brands has been asked yet (24 December 2026). If one objects, delete those four fields (or set `"hidden": true` to
take the whole brand down). Patagonia, Suunto, Vivobarefoot and Rip Curl ask for written permission first, so they get no pictures.

Every shown brand has its own link: `?brand=` and its name in lower case with hyphens, such as `?brand=mustang-survival`.

Shown to everyone since 24 December 2026. To hide the list again, set `kit` to `false` in `TAB_OPEN` in `app.js`. No brand here has agreed to or paid for a listing, so none may have `"featured": true`.

Each brand's name is written in Tidal Compass colours (`.kit-name` in `style.css`), never in the brand's own style. The names,
logos and pictures belong to their owners.

The app counts how often each profile is opened and each shop link tapped (`countKit` in `app.js`), by brand `name`. The counts
go through a Google Form to the Google Sheet "Kit Store taps". Renaming a brand here starts a new count under the new name.

## USA and Canada (hidden)

`brands-na.json` holds what US and Canadian users will see. It loads only when the US and Canadian beaches are on (`NA_LIVE` in
`app.js`, or `?na=1` on one phone), and so does the "Brands sold in" menu. `shops` gives brands from `brands.json` their own US (`US`) or
Canadian (`CA`) shop. `brands` are the extra ones that aren't listed for the UK and Ireland.

A brand is in only for a country its own website shows it sells in, checked on 24 December 2026. If the site just had the country in a
menu, or didn't say, it's left out; the private Google Sheet lists those to check. Brands show there with their name, our own words and a shop
link. No logos, photos, products or reviews until the brand says yes: US courts can award damages for each picture.

## iPhone app fields (30 Dec 2026)

- `"app": true` = the brand said yes. The iPhone app shows its full page. Brands that haven't answered follow `UNREPLIED`
  in `ios/tools/export_listings.js` (default `plain`: name and our own words, no logo, photos, products or reviews).
- `"aff": "<link>"` = the brand's affiliate link. The Shop button uses it and is marked "Ad".
- Coaches: `"app": true` in `coaches/coaches.json` (or in `SEA_SENSE` in app.js) = the coach said yes to the iPhone app.
  Only those coaches are in the app. Run `node ios/tools/export_listings.js` after any change.
