# 3D Forecast iPhone app (foundations)

Native SwiftUI app + Home Screen widget + subscriptions, reading one forecast file per beach from the data server
(`../server`). This is the starting point for the iOS beta (Feb 2027 half term) and TestFlight.

## What's here
| Folder | What it is |
|---|---|
| `project.yml` | The Xcode project, as a short text file. XcodeGen turns it into `TidalCompass.xcodeproj`. |
| `Packages/ForecastKit` | Shared engine for app and widgets: the forecast file format, Deal stream rule, tide and stream at any time, coldest water temp, Tidal Intensity wording, house units (24h, metric), the free-v-paid rule. Has tests. |
| `App` | The app: 3D Forecast screen (real data, no 3D scene yet), subscribe prompt (StoreKit 2), safety notice, privacy manifest, test subscriptions file. |
| `Widgets` | Small and medium Home Screen widgets (live "now" conditions). |
| `Shared` | Colours used by both. |

Bundle IDs: app `com.tidalcompass.beachforecast`, widget `com.tidalcompass.beachforecast.widgets`,
App Group `group.com.tidalcompass.beachforecast`. Subscriptions: `com.tidalcompass.beachforecast.monthly` and `.yearly`
(prices £3.99 / £29.99 are the *proposed* ones from the sales plan, test values only).

## Rising Tide alerts (rulebook T5, William 23 Dec 2026)
- A gentle red full-screen "Warning Rising Tide" (X or OK closes it) when the phone is in a bay or by cliffs and the tide
  there is rising (low water to high water), and when a cut-off beach is selected while its tide rises.
- With the app closed: the 19 nearest place spots are watched as 700m circles (Apple allows 20 per app); the 20th circle
  around the phone re-picks them when left. On entry, a notification if the tide is rising, else one timed for low water
  (cancelled on leaving). Needs location "Always"; with "While Using" it only works with the app open.
- Places come from the web app's `flood/` tiles (PR 18), so they must be merged and live before this works.
- Off until the person turns on "Rising Tide alerts" in the app. Only a spot rounded to about 1.5km is sent (to Copernicus,
  for the tide). Check the App Store privacy answers for this before submission.
- Untested on a phone: test by walking (or Xcode › Debug › Simulate Location) into St Margaret's Bay.

## First run on your Mac (copy and paste into Terminal)
1. Install Xcode 26 from the Mac App Store (free, about 15 GB). Open it once and accept the licence.
2. Install Homebrew (skip if `brew -v` already works):
   ```
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
3. Install XcodeGen and get the code:
   ```
   brew install xcodegen
   cd ~ && git clone https://github.com/tidalcompass/tidal-compass-deal.git
   cd tidal-compass-deal/ios && xcodegen && open TidalCompass.xcodeproj
   ```
4. In Xcode: pick an iPhone simulator at the top, press ▶︎. The app shows Deal's live forecast.
   Tap › to see the subscribe prompt; buying in the simulator uses the test file, no money moves.

## After the Apple Developer account is active
1. Find your Team ID: developer.apple.com › Account › Membership details (10 characters).
2. Put it in `project.yml` (`DEVELOPMENT_TEAM: "ABCDE12345"`), then run `xcodegen` again.
3. Plug in your iPhone, choose it at the top of Xcode, press ▶︎. Xcode registers the IDs and App Group for you
   (Automatic signing).
4. TestFlight: Product › Archive › Distribute App › App Store Connect. Then add testers in App Store Connect › TestFlight.

## Next to build (in order)
1. Port the 3D scene from the web app (`app.js` drawScene) to SwiftUI Canvas: the "eye view" from the beach,
   with no person anywhere (app or widget; William, 21 Dec 2026), flat compass strip above the Tide strip.
2. Beach picker and search (Deal, Portland Bill, Llançà, Wrightsville Beach): list places by `label`, "name, county, country code", e.g. "Deal, Kent, UK" (William, 23 Dec 2026).
3. Port the step-2 analysis (sea state, pop-ups, Planning Assistant) so it follows the analysis rulebook,
   ideally into the data server so web, app and widgets all say exactly the same thing.
4. Lock Screen widgets, Learn lessons, real Terms and Privacy pages.

Updating the shared test file: `python3 ../server/build_forecast.py deal --out Packages/ForecastKit/Tests/ForecastKitTests/Fixtures`
(may change the tests' expected values). Run the tests: `cd Packages/ForecastKit && swift test`.

## Flood Tide (storm surge, rulebook T6, William 24 Dec 2026)
- For the selected UK beach, on the same red screen as Rising Tide (Flood Tide first, one OK). Limits and Environment Agency
  areas from Pages `flood/surge.json`; official warnings from the EA real-time API (needs its credit line, shown under the credits);
  otherwise the four-part combination around high water (ForecastKit `Surge.swift`, using the forecast's `seaLevelHighs`).
- Checked when the forecast loads and when the app comes to the front; only while the app is open (no notification yet).
