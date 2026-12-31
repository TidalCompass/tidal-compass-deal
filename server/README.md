# Tidal Compass data server

Step 1 of the app (data collection) in one place: `build_forecast.py` fetches every source once and writes
one small JSON file per beach (`forecast/v1/<beach>.json`, about 30 KB). The iPhone app and its widgets read
that file instead of making ~90 model requests from every phone.

Standard-library Python 3.10+, no installs:

```
python3 server/build_forecast.py              # all beaches -> forecast/v1/
python3 server/build_forecast.py deal --out /tmp/fc
```

## Where it runs
GitHub Actions builds the files: a full build every 6 hours (`.github/workflows/forecast-data.yml`), wind and weather for the next 2 days every hour (`forecast-weather.yml`, `--weather-only`). They are published in two places:

1. **Our own host**, `https://data.tidalcompass.com/` (Cloudflare Pages, free plan), by `data-host.yml` after each refresh: `v1/` (forecasts, `countries.json`), `flood/`, `water/scotland.json`. The app asks here first.
2. **GitHub**: the `forecast-data` and `water-live` branches and this site's `flood/` folder. Builds up to 1.0 (6) read only these, and newer builds use them when our own host is down or more than 4 hours out of date (`DataHost.swift`). Don't remove them.

The address is on our own domain, so the host can change without an app update.

### Setting up the host (once)
1. Cloudflare account in the company's name. Token: Account API tokens > Create > Custom, permission Account / Cloudflare Pages / Edit.
2. Repo secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.
3. Run "Data host" once. It makes the project, claims the address, uploads, and prints the CNAME target as a notice.
4. In Wix (which runs tidalcompass.com's DNS) add a CNAME: host `data`, value from step 3. Change nothing else there. This must come after step 3, or the address gives a 522 error.

`server/host/gather.sh <folder>` collects the files; `npx wrangler@4 pages dev <folder>` serves them locally exactly as the host would.

## Before the paid launch
- **Open-Meteo commercial plan** (from about $29/month): the free tier is non-commercial only, and shared cloud IPs
  (GitHub Actions included) often hit its daily limit. Put the key in the repo secret `OPEN_METEO_API_KEY`;
  the script then uses the `customer-` hosts. The file lists any source it could not reach in `missing`.
- **Copernicus Marine**: the public WMTS works without a login. For production, switch to the Copernicus Marine
  Toolbox (`copernicusmarine subset`, one request per dataset instead of ~700 small ones) using William's account
  (secrets `COPERNICUSMARINE_SERVICE_USERNAME` / `COPERNICUSMARINE_SERVICE_PASSWORD`).

## File format (schema 1)
| Field | Meaning |
|---|---|
| `generatedAt` | UTC time the file was built |
| `missing` | sources not reached this run (`weather`, `marine`, `tide`, `streams`, `waves`) |
| `tides[]` | `t` (UTC), `heightM` (above chart datum where `levelDatum` = "chart datum"), `type` high/low |
| `seaLevelHighs[]` | Open-Meteo high waters, `t` (UTC) and `heightM` above mean sea level, for the Flood Tide (storm surge) check |
| `tidalCoefficient[]` | `date` (local), `value` 20 (weakest neaps) to 120 (strongest springs) |
| `hours[]` | hourly: `levelM`, `streamMs` (along-shore, + = towards `streams.left`), `waveMaxM` (largest wave, Met Office VCMX), `waveSigM`, `wavePeriodS`, `waveFromDeg`, `swellM`, `waveSource`, `airC`, `weatherCode`, `isDay`, `windKmh`, `gustKmh`, `windFromDeg`, `uv`, `pressureMb`, `visibilityKm`, `feelsC`, `rainMm` (in the hour before), `rainChance` (%), `cloudPct`, `humidityPct`, `waterC` |
| `credits[]` | attribution lines the licences require; show them in the app |
| `streams.note` | how well this beach's slack water times have been checked (web `slackNote`), or null |
| `noStreams` | why no tidal streams are shown at a beach without them (Dunnet Bay, Lerwick), else null |
| `bigTide`, `rip` | a real tide here (false at Llançà); surf rip currents happen here |
| `acts`, `actsNote`, `notSurf` | activities offered in Risk Awareness (null = all; Portland ["dive"], walking and fishing always added), note under the card, surfing line |

Interpretation (stream rule, sea state, Planning Assistant) is step 2 and must follow the analysis rulebook.
It still lives in the web app (`app.js`) and is the next thing to move into one shared place.
