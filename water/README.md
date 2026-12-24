# Water quality

Live since 24 Dec 2026 (`?wq=0` hides it). Rules and wording: "Water quality" in the analysis rulebook.

## ratings.json: official yearly ratings
One row per officially rated coastal beach: name, latitude, longitude, rating, who rates it (`sources`), water company for live
overflow reports. The app matches each beach to it by position, so adding a beach to the app needs no work here. Lakes and rivers
are left out, and so are beaches with no rating yet.

**Update every December** (Ireland every May). Take the ratings from the official lists below, never from map layers: on
24 Dec 2026 the open map copy for England still held last year's ratings for 59 beaches, and the Welsh copy was out of date too.
Positions can come from the map layers. Change the date in the app's `water/ratings.json?d=` link so phones fetch the new file.

| Where | Ratings | Positions |
|---|---|---|
| England | gov.uk, Bathing water classifications 2026 (OGL) | Environment Agency monitoring locations, via The Rivers Trust (OGL) |
| Wales | gov.wales, 2026 bathing water classifications (OGL) | Natural Resources Wales, via The Rivers Trust (OGL) |
| Scotland | SEPA Bathing Water Points (OGL); SEPA labels them for the next season, 2027 | same |
| N Ireland | DAERA, 2026 classifications (OGL) | DAERA monitoring points (OGL) |
| Ireland | EPA, 2022 to 2025 classifications (CC BY 4.0) | EPA, via the Heritage Council's copy |
| Llançà | Agència Catalana de l'Aigua 2025, Platja de Grifeu; reuse terms not confirmed | the app's own |

Not included: Jersey and Guernsey (their terms don't cover use in an app: ask first). Four Irish beaches whose position we couldn't
check are missing, e.g. Dooey, so a "nearest" there may not be the very nearest.

## Live reports
- England: each water company's own feed, read by the phone (CC BY 4.0).
- Scotland: `scotland.py`, run hourly by `.github/workflows/water.yml`, saved on the `water-live` branch.
- North Carolina: the state's swimming advisories, read by the phone.
- Wales: Welsh Water's feed states no licence, so it isn't used. N Ireland and Ireland: no live public feed found.
