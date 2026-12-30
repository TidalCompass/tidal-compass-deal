# Tidal Compass data server

Step 1 of the app (data collection) in one place: `build_forecast.py` fetches every source once and writes
one small JSON file per beach (`forecast/v1/<beach>.json`, about 30 KB). The iPhone app and its widgets read
that file instead of making ~90 model requests from every phone.

Standard-library Python 3.10+, no installs:

```
python3 server/build_forecast.py              # all beaches -> forecast/v1/
python3 server/build_forecast.py deal --out /tmp/fc
```

## Where it runs (beta)
GitHub Actions: full build every 6 hours (`.github/workflows/forecast-data.yml`), wind and weather for the next 2 days refreshed hourly (`forecast-weather.yml`, `--weather-only`), published on the `forecast-data` branch:
`https://raw.githubusercontent.com/tidalcompass/tidal-compass-deal/forecast-data/v1/deal.json`.
Free while the repo is public. Good enough for TestFlight; not for the paid launch (raw GitHub has no uptime promise).

## Before the paid launch
- **Open-Meteo commercial plan** (from about $29/month): the free tier is non-commercial only, and shared cloud IPs
  (GitHub Actions included) often hit its daily limit. Put the key in the repo secret `OPEN_METEO_API_KEY`;
  the script then uses the `customer-` hosts. The file lists any source it could not reach in `missing`.
- **Copernicus Marine**: the public WMTS works without a login. For production, switch to the Copernicus Marine
  Toolbox (`copernicusmarine subset`, one request per dataset instead of ~700 small ones) using William's account
  (secrets `COPERNICUSMARINE_SERVICE_USERNAME` / `COPERNICUSMARINE_SERVICE_PASSWORD`).
- **Host**: Cloudflare R2 or AWS S3 + CDN, about £0–5/month at launch volumes.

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
