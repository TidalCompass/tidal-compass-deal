#!/usr/bin/env python3
"""Tidal Compass data server: builds one forecast file per beach.

Step 1 of the app (data collection): every source is fetched here, once, instead of on every phone.
The iPhone app, its widgets and (later) the web app then read one small JSON file per beach.

Sources (same as the web app, see /data-sources.md in project memory):
  - Tide level and tidal stream: Met Office North-West Shelf 1.5 km model (Mediterranean model for Llançà)
    via the public Copernicus Marine WMTS. "Generated using E.U. Copernicus Marine Service Information."
  - Waves: Met Office NWS wave model 1.5 km (largest wave VCMX, typical VHM0, peak period VTPK, direction VMDR, swell VHM0_SW1).
  - Weather, wind, UV, pressure, visibility: Met Office UKV/global via Open-Meteo (CC BY 4.0, Met Office data CC BY-SA 4.0).
  - Water temperature and 15 days of past sea level (for the tidal coefficient): Open-Meteo marine.
    The free Open-Meteo tier is for non-commercial use: set OPEN_METEO_API_KEY (commercial plan) before the paid launch.

Standard library only, so it runs anywhere Python 3.10+ runs (GitHub Actions, a small server, a Mac).

Usage:
  python3 server/build_forecast.py                 # all beaches into ./forecast/v1/
  python3 server/build_forecast.py deal --out /tmp # one beach
"""
from __future__ import annotations

import argparse
import glob
import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from zoneinfo import ZoneInfo

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from beaches import BEACHES  # noqa: E402

SCHEMA = 1
HOUR = 3600
DAY = 86400
AHEAD_DAYS = 5   # forecast range: now + 5 days (William, 23 Dec 2026; same as the web app)
UA = "TidalCompassDataServer/1 (+https://tidalcompass.github.io/tidal-compass-deal/)"
WMTS = "https://wmts.marine.copernicus.eu/teroWmts?SERVICE=WMTS&VERSION=1.0.0&REQUEST=GetFeatureInfo&LAYER="
WAVE_VARS = ["VHM0", "VCMX", "VTPK", "VMDR", "VHM0_SW1"]
CREDITS = [
    "Tide, tidal streams and waves: Met Office model data. Generated using E.U. Copernicus Marine Service Information.",
    "Weather and wind: contains Met Office data licensed under CC BY-SA 4.0, via Open-Meteo.com (CC BY 4.0).",
    "Water temperature and tidal coefficient: Open-Meteo.com (CC BY 4.0).",
]


US_CREDITS = [
    "Tide: NOAA tide predictions (NOAA CO-OPS), heights above Mean Lower Low Water; Open-Meteo sea level if NOAA can't be reached.",
    "Waves: Copernicus global wave model. Generated using E.U. Copernicus Marine Service Information.",
    "Weather, wind, water temperature: Open-Meteo.com (CC BY 4.0).",
]
CA_CREDITS = [
    "Tide: worked out from the tidal constants of a nearby gauge, TICON-4 (Hart-Davis et al., CC BY 4.0), heights above chart datum.",
    "Waves: Copernicus global wave model. Generated using E.U. Copernicus Marine Service Information.",
    "Weather, wind, water temperature: Open-Meteo.com (CC BY 4.0).",
]
EMERGENCY = {"UK": "call 999 and ask for the Coastguard", "Ireland": "call 112 or 999 and ask for the Coast Guard", "ES": "call 112", "USA": "call 911 and ask for the Coast Guard",
             "CA": "call 911, or the Canadian Coast Guard on VHF 16 or *16 from a mobile"}
# Units per beach (agreed with the web app's US/Canada thread, 24 Dec 2026): beaches/<key>.js `units`; default imperial for the US only.
IMPERIAL = {"USA", "US"}


# ---------- HTTP ----------
def get_json(url: str, tries: int = 3):
    for k in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except Exception:  # network blip, 5xx, bad JSON: try again, then give up quietly
            if k == tries - 1:
                return None
            time.sleep(1 + 2 * k)


def num(v):
    return v if isinstance(v, (int, float)) and math.isfinite(v) else None


# ---------- Met Office via Copernicus WMTS (one value per request) ----------
def wmts_url(beach: dict, layer: str, t: int) -> str:
    stamp = datetime.fromtimestamp(t, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return (WMTS + layer + "&STYLE=&TILEMATRIXSET=EPSG:3857&TILEMATRIX=12&" + beach["cell"]
            + "&INFOFORMAT=application/json&TIME=" + stamp)


def wmts_values(pool: ThreadPoolExecutor, beach: dict, layer: str, times: list[int]) -> list:
    def one(t):
        j = get_json(wmts_url(beach, layer, t), tries=2)
        try:
            return num(j["features"][0]["properties"]["value"])
        except Exception:
            return None
    return list(pool.map(one, times))


def series(pool, beach, layer, start, end, every_h=1):
    ts = list(range(start, end + 1, every_h * HOUR))
    return [(t, v) for t, v in zip(ts, wmts_values(pool, beach, layer, ts)) if v is not None]


# ---------- Tide turns (ported from app.js turns / sharpen) ----------
def turns(pts: list[tuple[int, float]]) -> list[dict]:
    """Highs and lows from evenly spaced levels: the top of a parabola through the 3 points around each turn."""
    out = []
    for i in range(3, len(pts) - 3):
        near = [h for _, h in pts[i - 3:i + 4]]
        t, h = pts[i]
        k = 1 if h == max(near) else -1 if h == min(near) else 0
        if not k or pts[i - 1][1] == h:
            continue
        a, c = pts[i - 1][1], pts[i + 1][1]
        bend = a - 2 * h + c
        x = (a - c) / (2 * bend) if bend else 0
        out.append({"t": round(t + x * (pts[i + 1][0] - t)), "h": h - (a - c) * x / 4, "k": k})
    return out


def sharpen(pool, beach, tt: list[dict]) -> list[dict]:
    """Pin each turn down with the 15-minute sea level (5 readings around it)."""
    q = 15 * 60
    starts = [round(p["t"] / q) * q - 2 * q for p in tt]
    flat = [s + k * q for s in starts for k in range(5)]
    vals = wmts_values(pool, beach, beach["phy"] + beach["level15"], flat)
    out = []
    for j, p in enumerate(tt):
        v = vals[j * 5:j * 5 + 5]
        if any(x is None for x in v):
            out.append(p)
            continue
        m = v.index(max(v) if p["k"] > 0 else min(v))
        if m < 1 or m > 3:
            out.append(p)
            continue
        a, b, c = v[m - 1], v[m], v[m + 1]
        bend = a - 2 * b + c
        x = (a - c) / (2 * bend) if bend else 0
        out.append({"t": round(starts[j] + (m + x) * q), "h": b - (a - c) * x / 4, "k": p["k"]})
    return out


# ---------- Tidal coefficient (ported from app.js coefOf) ----------
def coefficients(om_turns: list[dict], zone: ZoneInfo, days: list[str]) -> dict[str, int]:
    """20 (deepest weak neaps) to 120 (biggest strong springs): the day's largest rise or fall against the
    smallest and largest in the last 15 days and the days ahead (Open-Meteo sea level, the only 18+ day source)."""
    if len(om_turns) < 8 or (om_turns[-1]["t"] - om_turns[0]["t"]) / DAY < 12:
        return {}
    rs = [((p["t"] + o["t"]) / 2, abs(p["h"] - o["h"])) for o, p in zip(om_turns, om_turns[1:])]
    lo, hi = min(r for _, r in rs), max(r for _, r in rs)
    if hi - lo < 0.05:
        return {}
    out = {}
    for d in days:
        today = [r for t, r in rs if datetime.fromtimestamp(t, zone).date().isoformat() == d]
        if today:
            out[d] = round(20 + 100 * (max(today) - lo) / (hi - lo))
    return out


# ---------- NOAA CO-OPS tide predictions (US beaches) ----------
NOAA = ("https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?application=TidalCompass&datum=MLLW"
        "&time_zone=gmt&units=metric&format=json&product=predictions")


def noaa_tides(station: str, start: int, end: int):
    """Hourly heights and the exact highs and lows above MLLW. Returns (level [(t, h)], turns [{t, h, k}]) or None."""
    ymd = lambda t: datetime.fromtimestamp(t, timezone.utc).strftime("%Y%m%d")
    q = f"{NOAA}&station={station}&begin_date={ymd(start)}&end_date={ymd(end + DAY)}&interval="
    hourly, hilo = get_json(q + "h"), get_json(q + "hilo")
    if not hilo or "predictions" not in hilo:
        return None
    t_of = lambda x: int(datetime.strptime(x, "%Y-%m-%d %H:%M").replace(tzinfo=timezone.utc).timestamp())
    level = [(t_of(p["t"]), float(p["v"])) for p in (hourly or {}).get("predictions", []) if p.get("v") not in ("", None)]
    tt = [{"t": t_of(p["t"]), "h": float(p["v"]), "k": 1 if p["type"] == "H" else -1}
          for p in hilo["predictions"] if p.get("v") not in ("", None)]
    if len(level) < 20:
        level = half_waves(tt)   # about half of NOAA's stations give only highs and lows (web `between`)
    return [(t, h) for t, h in level if start <= t <= end], tt


def half_waves(tt: list[dict]) -> list[tuple[int, float]]:
    """Hourly heights between highs and lows as the usual tide-table curve: a smooth half wave from each to the next."""
    out = []
    if len(tt) < 2:
        return out
    t, i = -(-tt[0]["t"] // HOUR) * HOUR, 1
    while t <= tt[-1]["t"]:
        while tt[i]["t"] < t:
            i += 1
        a, b = tt[i - 1], tt[i]
        out.append((t, (a["h"] + b["h"]) / 2 + (a["h"] - b["h"]) / 2 * math.cos(math.pi * (t - a["t"]) / (b["t"] - a["t"]))))
        t += HOUR
    return out


# ---------- Canada: tide from tidal constants (TICON-4, CC BY 4.0; web harmAt / harmTides) ----------
HARM_0 = int(datetime(2027, 10, 1, tzinfo=timezone.utc).timestamp())


def harm_at(b: dict, t: int) -> float:
    """Each row: [degrees an hour, metres, degrees at HARM_0, metres a year it grows]; plus the average level above chart datum."""
    yrs, hrs = (t - HARM_0) / (8766 * HOUR), (t - HARM_0) / HOUR
    return b["mean_level"] + sum((a + g * yrs) * math.cos(math.radians(p + w * hrs)) for w, a, p, g in b["harm"])


def harm_tides(b: dict, start: int, end: int):
    """Hourly heights, and highs and lows found every 15 minutes with a parabola through the turn (as the web app)."""
    q = HOUR // 4
    level = [(t, harm_at(b, t)) for t in range(start, end + 1, HOUR)]
    tt, t, a, c0 = [], start + q, harm_at(b, start), None
    bb = harm_at(b, t)
    while t < end:
        c = harm_at(b, t + q)
        k = 1 if bb > a and bb >= c else -1 if bb < a and bb <= c else 0
        if k:
            bend = a - 2 * bb + c
            x = (a - c) / (2 * bend) if bend else 0
            tt.append({"t": round(t + x * q), "h": bb - (a - c) * x / 4, "k": k})
        a, bb, t = bb, c, t + q
    return level, tt


# ---------- Open-Meteo ----------
def open_meteo(beach: dict):
    key = os.environ.get("OPEN_METEO_API_KEY")
    host = "customer-" if key else ""
    where = (f"latitude={beach['lat']}&longitude={beach['lon']}&timeformat=unixtime&timezone=GMT"
             f"&forecast_days={AHEAD_DAYS + 1}" + (f"&apikey={urllib.parse.quote(key)}" if key else ""))
    marine = get_json(f"https://{host}marine-api.open-meteo.com/v1/marine?{where}&past_days=15&cell_selection=sea"
                      "&hourly=sea_level_height_msl,swell_wave_height,wave_period,wave_height,wave_direction,sea_surface_temperature")
    sky = get_json(f"https://{host}api.open-meteo.com/v1/forecast?{where}&past_days=1&wind_speed_unit=kmh"
                   f"&models={beach['weather_models']}"
                   "&hourly=temperature_2m,weather_code,is_day,wind_speed_10m,wind_gusts_10m,wind_direction_10m,uv_index,pressure_msl,visibility,"
                   "apparent_temperature,precipitation,precipitation_probability,cloud_cover,relative_humidity_2m")
    return marine, sky


# Hourly weather refresh (27 Dec 2026): the full build (tides, streams, waves from the Met Office) takes over an hour and
# the ocean models only update once or twice a day, so it runs every 6 hours. In between, this refreshes just the wind and
# weather for the next 2 days, once an hour, so the app's wind is never more than about an hour old.
# Kept small for the Open-Meteo plan's monthly allowance: 10 variables, 2 days, no past days, and only the first model
# (the Met Office covers all 10 for 2 days; anything it lacks keeps the full build's value).
QUICK_VARS = ("temperature_2m", "weather_code", "is_day", "wind_speed_10m", "wind_gusts_10m", "wind_direction_10m",
              "apparent_temperature", "precipitation", "cloud_cover", "relative_humidity_2m")
QUICK_FIELDS = {"temperature_2m": "airC", "weather_code": "weatherCode", "is_day": "isDay",
                "wind_speed_10m": "windKmh", "wind_gusts_10m": "gustKmh", "wind_direction_10m": "windFromDeg",
                "apparent_temperature": "feelsC", "precipitation": "rainMm", "cloud_cover": "cloudPct", "relative_humidity_2m": "humidityPct"}


def refresh_weather(path: str) -> bool:
    """Update one published forecast file in place with the latest wind and weather. False if nothing changed."""
    with open(path) as f:
        data = json.load(f)
    b = BEACHES.get(data.get("beach"))
    if not b:
        return False
    key = os.environ.get("OPEN_METEO_API_KEY")
    host = "customer-" if key else ""
    sky = get_json(f"https://{host}api.open-meteo.com/v1/forecast?latitude={b['lat']}&longitude={b['lon']}"
                   f"&timeformat=unixtime&timezone=GMT&forecast_days=2&wind_speed_unit=kmh&models={b['weather_models'].split(',')[0]}"
                   f"&hourly={','.join(QUICK_VARS)}" + (f"&apikey={urllib.parse.quote(key)}" if key else ""))
    if not sky or "hourly" not in sky:
        return False
    a, models = sky["hourly"], b["weather_models"].split(",")
    rows = {n_t: n for n, n_t in enumerate(a["time"])}
    changed = 0
    for h in data.get("hours", []):
        n = rows.get(int(datetime.strptime(h["t"], "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc).timestamp()))
        if n is None:
            continue
        for var, field in QUICK_FIELDS.items():
            v = model_value(a, var, n, models)
            if v is not None:
                h[field] = v
                changed += 1
    if not changed:
        return False
    data["generatedAt"] = iso(int(time.time()))
    with open(path, "w") as f:
        json.dump(data, f, separators=(",", ":"))
    return True


def model_value(hourly: dict, var: str, n: int, models: list[str]):
    """First model in the list that has a value (Met Office first), else the plain variable."""
    for m in models:
        v = num((hourly.get(f"{var}_{m}") or [None] * (n + 1))[n])
        if v is not None:
            return v
    return num((hourly.get(var) or [None] * (n + 1))[n])


# ---------- Build one beach ----------
def build(key: str, pool: ThreadPoolExecutor) -> dict:
    b = BEACHES[key]
    zone = ZoneInfo(b["zone"])
    now = int(time.time())
    h0 = now - now % HOUR
    local_midnight = int(datetime.fromtimestamp(h0, zone).replace(hour=0, minute=0, second=0).timestamp())
    start = local_midnight - 3 * HOUR            # so today's early tides are in the High and Low lines
    end = h0 + AHEAD_DAYS * DAY
    marine, sky = open_meteo(b)
    missing = [name for name, d in (("weather", sky), ("marine", marine)) if not d or "hourly" not in d]
    if missing:
        print(f"{key}: Open-Meteo {' and '.join(missing)} not available", file=sys.stderr)
        sky = None if "weather" in missing else sky
        marine = None if "marine" in missing else marine

    # Tide: NOAA predictions for US beaches, else Met Office / Copernicus sea level hourly. Stream hourly.
    # Waves 2-hourly to +40h then 3-hourly (as the web app does); the global wave model only every 3 hours.
    noaa = noaa_tides(b["noaa"], start, end) if b.get("noaa") else harm_tides(b, start, end) if b.get("harm") else None
    if b.get("noaa") or b.get("harm"):
        level = noaa[0] if noaa else []
    else:
        level = series(pool, b, b["phy"] + b["level"], start, end)
    stream = series(pool, b, b["phy"] + b["current"], start, end) if b["streams"] and b["current"] else []
    if b.get("wave_step") == 3:
        first = (h0 - 2 * HOUR) // (3 * HOUR) * (3 * HOUR)
        wave_ts = list(range(first, end + 1, 3 * HOUR))
    else:
        wave_ts = list(range(h0 - 2 * HOUR, h0 + 40 * HOUR + 1, 2 * HOUR)) + list(range(h0 + 43 * HOUR, end + 1, 3 * HOUR))
    wave_cols = {v: wmts_values(pool, b, b["wav"] + v, wave_ts) for v in WAVE_VARS}
    waves = {t: {v: wave_cols[v][i] for v in WAVE_VARS} for i, t in enumerate(wave_ts)
             if wave_cols["VCMX"][i] is not None and wave_cols["VHM0"][i] is not None}

    if noaa:
        mo_turns = noaa[1]                      # NOAA gives the exact highs and lows
    else:
        mo_turns = turns(level) if len(level) > 20 else []
        if len(mo_turns) >= 3 and b["level15"]:
            mo_turns = sharpen(pool, b, mo_turns)
    # Measured-gauge correction (web LATE, SIZE): the real tide runs `late` minutes after the model and is `size` times as big.
    # A third number (Solent, web LATE_HW, 24 Dec 2026) takes the place of `late` for high water only.
    fix = list(b.get("tide_fix") or [0, 1])
    late, size = fix[0] or 0, fix[1] if len(fix) > 1 and fix[1] is not None else 1
    late_hw = fix[2] if len(fix) > 2 and fix[2] is not None else late
    if (late or late_hw or size != 1) and not noaa:
        level = [(t + late * 60, h * size) for t, h in level]
        mo_turns = [{**p, "t": p["t"] + (late_hw if p["k"] > 0 else late) * 60, "h": p["h"] * size} for p in mo_turns]
    if not level:
        missing.append("tide")
    if b["streams"] and not stream:
        missing.append("streams")
    if not waves:
        missing.append("waves")

    # Open-Meteo rows by time.
    hours = {}
    om_turns = []
    if sky:
        a = sky["hourly"]
        models = b["weather_models"].split(",")
        for n, t in enumerate(a["time"]):
            vis = model_value(a, "visibility", n, [b["vis_model"]] if b["vis_model"] else models)
            hours[t] = {
                "airC": model_value(a, "temperature_2m", n, models),
                "weatherCode": model_value(a, "weather_code", n, models),
                "isDay": model_value(a, "is_day", n, models),
                "windKmh": model_value(a, "wind_speed_10m", n, models),
                "gustKmh": model_value(a, "wind_gusts_10m", n, models),
                "windFromDeg": model_value(a, "wind_direction_10m", n, models),
                "uv": model_value(a, "uv_index", n, models),
                "pressureMb": model_value(a, "pressure_msl", n, models),
                "visibilityKm": None if vis is None else round(vis / 1000, 1),
                # Weather pop-up (30 Dec 2026). Chance of rain from best match: the Met Office one here only moves in steps of a third.
                "feelsC": model_value(a, "apparent_temperature", n, models),
                "rainMm": model_value(a, "precipitation", n, models),
                "rainChance": model_value(a, "precipitation_probability", n, [m for m in models if m == "best_match"] or models),
                "cloudPct": model_value(a, "cloud_cover", n, models),
                "humidityPct": model_value(a, "relative_humidity_2m", n, models),
            }
    if marine:
        m = marine["hourly"]
        for n, t in enumerate(m["time"]):
            if t < start:
                continue
            row = hours.setdefault(t, {})
            row["waterC"] = num(m["sea_surface_temperature"][n])
            hs = num(m["wave_height"][n])
            # Fallback waves only: 1.8 x total wave height stands in for the largest wave when the Met Office model is missing.
            row["fallbackWaves"] = None if hs is None else {
                "waveSigM": hs, "waveMaxM": round(hs * 1.8, 2), "wavePeriodS": num(m["wave_period"][n]),
                "waveFromDeg": num(m["wave_direction"][n]), "swellM": num(m["swell_wave_height"][n])}
        om_turns = turns([(t, num(h)) for t, h in zip(m["time"], m["sea_level_height_msl"]) if num(h) is not None])

    def level_at_hour(t):
        """Sea level at an exact hour, eased between the (possibly shifted) model points."""
        for (ta, a), (tb, c) in zip(level, level[1:]):
            if ta <= t <= tb:
                return a + (c - a) * (t - ta) / ((tb - ta) or 1)
        return None
    level_at = {t: level_at_hour(t) for t in range(start, end + 1, HOUR)}
    # + = flowing to your LEFT as you look out to sea (curSign in app.js: -1 where left is west or south).
    sign = b.get("cur_sign", 1)
    stream_at = {t: v * sign for t, v in stream}
    cd = b["cd"]
    rows = []
    for t in range(start, end + 1, HOUR):
        h = hours.get(t, {})
        w = waves.get(t) or interpolate_waves(waves, t)
        fb = h.pop("fallbackWaves", None) if h else None
        src = ("copernicus" if b.get("wave_step") == 3 else "metoffice") if w else "openmeteo" if fb else None
        row = {
            "t": iso(t),
            "levelM": None if level_at.get(t) is None else round(level_at[t] + (cd or 0), 2),
            "streamMs": None if stream_at.get(t) is None else round(stream_at[t], 3),
            "waveMaxM": rnd(w["VCMX"]) if w else fb["waveMaxM"] if fb else None,
            "waveSigM": rnd(w["VHM0"]) if w else fb["waveSigM"] if fb else None,
            "wavePeriodS": rnd(w["VTPK"], 1) if w else fb["wavePeriodS"] if fb else None,
            "waveFromDeg": rnd(w["VMDR"], 0) if w else fb["waveFromDeg"] if fb else None,
            "swellM": rnd(w["VHM0_SW1"]) if w else fb["swellM"] if fb else None,
            "waveSource": src,
            **h,
        }
        if any(v is not None for k, v in row.items() if k not in ("t", "waveSource")):
            rows.append(row)

    days = sorted({datetime.fromtimestamp(t, zone).date().isoformat() for t in range(h0, end, DAY)})
    tides = mo_turns if len(mo_turns) >= 3 else om_turns
    return {
        "schema": SCHEMA,
        "beach": key,
        "name": b["name"],
        "area": b["area"],
        # Search and picker label: "name, county, country code" (William, 23 Dec 2026), e.g. "Deal, Kent, UK".
        "label": b.get("label") or f"{b['name']}, {b['county']}, {b['country']}",
        "timeZone": b["zone"],
        "facesDeg": b["faces"],
        "lat": b["lat"],
        "lon": b["lon"],
        # Stream along the shore: + = towards `left` (as you look out to sea); fullMs = top speed at strong springs;
        # rule = the beach's local stream rule (direction and turn times), which wins over the model's direction.
        "streams": {"left": b["left"], "right": b["right"], "fullMs": b["full_ms"], "rule": b["rule"],
                    # rule "clock": [hours after HW when it turns to your left, and to your right] (web BEACH.clock)
                    "clock": b.get("clock"),
                    "note": b.get("slack_note")} if b["streams"] else None,
        # Risk Awareness (web planAt, v=199): a real tide (not Llançà), surf rip currents, the activities offered here
        # (null = all), a note shown under the card, and the surf line (no beach has surf reports yet).
        "bigTide": b.get("big_tide", True), "rip": b.get("rip", False), "acts": b.get("acts"),
        "actsNote": b.get("acts_note"), "notSurf": b.get("not_surf"),
        # Why no streams are shown (Dunnet Bay, Lerwick); the app shows it in Data & safety.
        "noStreams": None if b["streams"] else b.get("no_streams"),
        # A stream runs here but its times aren't confirmed: say so, with no direction or slack time (web UNSURE).
        "streamsUnsure": (not b["streams"]) and b.get("streams_unsure", False),
        # Heights above chart datum only when they really are (a US beach whose NOAA tides failed falls back to Open-Meteo levels).
        "levelDatum": "chart datum" if cd is not None and (noaa or not b.get("noaa")) else "model mean sea level",
        "generatedAt": iso(now),
        "missing": missing,   # sources that could not be reached this run; the app says so rather than guessing
        "tidesSource": (("ticon" if b.get("harm") else "noaa") if noaa else "metoffice") if len(mo_turns) >= 3 else "openmeteo",
        # Emergency wording by country (web app SOS): UK/Ireland 999 Coastguard, Spain 112, USA 911 Coast Guard.
        "emergency": b.get("emergency") or EMERGENCY.get(b["country"], EMERGENCY["UK"]),
        "units": b.get("units") or ("imperial" if b["country"] in IMPERIAL else "metric"),
        "tides": [{"t": iso(p["t"]), "heightM": round(p["h"] + (cd or 0) if len(mo_turns) >= 3 else p["h"], 2),
                   "type": "high" if p["k"] > 0 else "low"} for p in tides if p["t"] >= start],
        # Open-Meteo high waters, metres above mean sea level: the Flood Tide (storm surge) check compares them with
        # flood/surge.json `tide` limits, which are on the same scale (web surgeTide, rulebook T6).
        "seaLevelHighs": [{"t": iso(p["t"]), "heightM": round(p["h"], 2)} for p in om_turns if p["k"] > 0 and p["t"] >= start],
        "tidalCoefficient": [{"date": d, "value": v} for d, v in coefficients(om_turns, zone, days).items()],
        "hours": rows,
        "credits": US_CREDITS if b.get("noaa") else CA_CREDITS if b.get("harm") else CREDITS,
    }


def interpolate_waves(waves: dict, t: int):
    """Waves at any hour, eased between the model's steps (directions the short way round)."""
    after = [s for s in waves if s >= t]
    before = [s for s in waves if s < t]
    if not after or not before:
        return None
    a, b = max(before), min(after)
    if b - a > 6 * HOUR:   # 3-hourly global model: allow one missing step
        return None
    f = (t - a) / (b - a)
    out = {}
    for v in WAVE_VARS:
        x, y = waves[a][v], waves[b][v]
        if x is None or y is None:
            out[v] = x if x is not None else y
        elif v == "VMDR":
            d = ((y - x) % 360 + 540) % 360 - 180
            out[v] = (x + d * f + 360) % 360
        else:
            out[v] = x + (y - x) * f
    return out


def rnd(v, n=2):
    return None if v is None else round(v, n)


def iso(t: int) -> str:
    return datetime.fromtimestamp(t, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("beaches", nargs="*", default=list(BEACHES), help="beach keys (default: all)")
    ap.add_argument("--out", default="forecast/v1", help="output folder")
    ap.add_argument("--shard", default=None, help="i/n: build only every n-th beach starting at i (parallel jobs, 428+ beaches)")
    ap.add_argument("--weather-only", action="store_true", help="refresh wind and weather in the files already in --out (hourly job)")
    args = ap.parse_args()
    if args.weather_only:
        files = sorted(glob.glob(os.path.join(args.out, "*.json")))
        files = [p for p in files if os.path.basename(p)[:-5] in BEACHES]
        with ThreadPoolExecutor(max_workers=8) as pool:
            done = sum(pool.map(refresh_weather, files))
        print(f"weather refreshed for {done} of {len(files)} beaches")
        index = os.path.join(args.out, "index.json")
        if os.path.exists(index):
            with open(index) as f:
                ix = json.load(f)
            for e in ix.get("beaches", []):
                p = os.path.join(args.out, e["beach"] + ".json")
                if os.path.exists(p):
                    with open(p) as f:
                        e["generatedAt"] = json.load(f).get("generatedAt", e["generatedAt"])
            with open(index, "w") as f:
                json.dump(ix, f, separators=(",", ":"))
        sys.exit(0 if done or not files else 1)
    os.makedirs(args.out, exist_ok=True)
    print("Open-Meteo: commercial key in use" if os.environ.get("OPEN_METEO_API_KEY") else "Open-Meteo: no key (free tier)")
    index = []
    failed = 0
    with ThreadPoolExecutor(max_workers=8) as pool:
        if args.shard:
            i, n = (int(x) for x in args.shard.split("/"))
            args.beaches = sorted(args.beaches)[i::n]
        for key in args.beaches:
            t0 = time.time()
            try:
                data = build(key, pool)
            except Exception as e:  # one beach failing must not stop the others
                print(f"{key}: FAILED {e!r}", file=sys.stderr)
                failed += 1
                continue
            if not data["hours"]:
                print(f"{key}: no data, file not written", file=sys.stderr)
                failed += 1
                continue
            with open(os.path.join(args.out, f"{key}.json"), "w") as f:
                json.dump(data, f, separators=(",", ":"))
            index.append({"beach": key, "name": data["name"], "generatedAt": data["generatedAt"]})
            print(f"{key}: {len(data['hours'])} hours, {len(data['tides'])} tides, waves from "
                  f"{sum(1 for h in data['hours'] if h['waveSource'] in ('metoffice', 'copernicus'))} model hours, {time.time() - t0:.0f}s")
    with open(os.path.join(args.out, f"index-{args.shard.replace('/', 'of')}.json" if args.shard else "index.json"), "w") as f:
        json.dump({"schema": SCHEMA, "beaches": index}, f, separators=(",", ":"))
    # The app's country switch (server/countries.json), published next to the forecasts.
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "countries.json")) as src, open(os.path.join(args.out, "countries.json"), "w") as f:
        json.dump({"off": json.load(src)["off"]}, f, separators=(",", ":"))
    sys.exit(1 if failed == len(args.beaches) else 0)


if __name__ == "__main__":
    main()
