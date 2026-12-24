"""Builds surge.json, the per-beach limits for the Flood Tide (storm surge) screen (see README.md, "Flood Tide").

For each UK beach in app.js and beaches/: tide = high water that only 1 in 10 predicted tides beats (Open-Meteo sea level, m above mean sea),
wave = the typical wave height (Met Office VHM0, m) beaten 1 hour in 10, areas = Environment Agency coastal and tidal flood
WARNING areas within 6km (England only). Run it again when a beach is added: pip install numpy utide shapely && python3 surge.py
"""
import json
import math
import re
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from pathlib import Path

import numpy as np
import shapely
import utide

HERE = Path(__file__).parent
AREA_KM = 6
TODAY = date.today()


def get(url):
    for wait in (1, 3, 9, 0):
        try:
            with urllib.request.urlopen(url, timeout=40) as r:
                return json.load(r)
        except (OSError, ValueError):
            if not wait:
                raise
            time.sleep(wait)


def beaches():
    for f in sorted((HERE.parent / "beaches").glob("*.js")):   # beaches kept in their own file
        if not f.name.startswith("list"):
            b = json.loads(re.search(r"TC_ENTRY = (.*);", f.read_text())[1])
            if b.get("country") in ("US", "CA"):   # outside the Met Office wave model
                continue
            yield b["key"], b["lat"], b["lon"], b["cell"], "NWSHELF_ANALYSISFORECAST_WAV_004_014/cmems_mod_nws_wav_anfc_1.5km_PT1H-i_202511/"
    src = (HERE.parent / "app.js").read_text()
    for m in re.finditer(r'key: "([\w-]+)", name:.*?lat: ([\d.-]+), lon: ([\d.-]+)(.*?)cell: "([^"]+)"(.*?)wav: "([^"]+)"', src, re.S):
        key, lat, lon, _, cell, _, wav = m.groups()
        if "NWSHELF" in wav:
            yield key, float(lat), float(lon), cell, wav


def tide_limit(lat, lon):
    d = get("https://marine-api.open-meteo.com/v1/marine?cell_selection=sea&hourly=sea_level_height_msl"
            f"&latitude={lat}&longitude={lon}&start_date={TODAY - timedelta(400)}&end_date={TODAY}")["hourly"]
    h = np.array(d["sea_level_height_msl"], float)
    ok = np.isfinite(h)
    fit = utide.solve(np.array(d["time"], "M8[ns]")[ok], h[ok], lat=lat, method="ols", conf_int="none", trend=False, verbose=False)
    # 19 years, so the slow 18.6-year change in the size of tides is evened out.
    t = np.arange(f"{TODAY.year - 10}-01-01", f"{TODAY.year + 9}-01-01", dtype="M8[h]").astype("M8[ns]")
    p = utide.reconstruct(t, fit, verbose=False, min_SNR=0).h
    a, b, c = p[:-2], p[1:-1], p[2:]
    top = (b >= a) & (b > c)
    high = b[top] - (a[top] - c[top]) ** 2 / (8 * (a[top] - 2 * b[top] + c[top]))
    return round(float(np.percentile(high, 90)), 2)


def wave_limit(cell, wav):
    base = "https://wmts.marine.copernicus.eu/teroWmts?SERVICE=WMTS&VERSION=1.0.0&REQUEST=GetFeatureInfo&LAYER=" + wav
    base += "VHM0&STYLE=&TILEMATRIXSET=EPSG:3857&TILEMATRIX=12&" + cell + "&INFOFORMAT=application/json&TIME="
    # A year of days, at hours that step through the day and the tide.
    times = [f"{TODAY - timedelta(k + 2)}T{k * 7 % 24:02d}:00:00Z" for k in range(365)]
    with ThreadPoolExecutor(8) as ex:
        got = [f["features"][0]["properties"].get("value") for f in ex.map(lambda t: get(base + t), times) if f.get("features")]
    v = [x for x in got if isinstance(x, (int, float))]
    return round(float(np.percentile(v, 90)), 1) if len(v) > 300 else None


def warning_areas(lat, lon):
    out = []
    near = get(f"https://environment.data.gov.uk/flood-monitoring/id/floodAreas?lat={lat}&long={lon}&dist=40&_limit=500")["items"]
    for a in near:
        if re.match(r"\d{3}FW[CT]", a["notation"]):
            shape = get(a["polygon"].replace("http:", "https:"))["features"]
            parts = shapely.make_valid([shapely.geometry.shape(f["geometry"]) for f in shape])
            km = [math.cos(math.radians(lat)) * 111.2, 111.2]
            if shapely.distance(shapely.transform(parts, lambda c: (c - [lon, lat]) * km), shapely.Point(0, 0)).min() <= AREA_KM:
                out.append(a["notation"])
    return sorted(out)


def one(b):
    key, lat, lon, cell, wav = b
    return key, {"tide": tide_limit(lat, lon), "wave": wave_limit(cell, wav), "areas": warning_areas(lat, lon)}


def main():
    with ThreadPoolExecutor(4) as ex:
        out = dict(ex.map(one, beaches()))
    (HERE / "surge.json").write_text("{\n" + ",\n".join(f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in out.items()) + "\n}\n")


if __name__ == "__main__":
    main()
