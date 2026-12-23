"""Tidal data and tide maths for the location checker.

Reads three separate tidal models from the public Copernicus Marine map service (no login) and the measured tide gauges of
the Environment Agency (Britain) and the Marine Institute (Ireland), fits the tide to each, and works out when the stream turns and when high water is.
"""
import math
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from urllib.parse import quote

import numpy as np
import requests

WMTS = "https://wmts.marine.copernicus.eu/teroWmts"
EA = "https://environment.data.gov.uk/flood-monitoring/id"
MI = "https://erddap.marine.ie/erddap/tabledap/IrishNationalTideGaugeNetwork.json"
NWS = "NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-"
IBI = "IBI_ANALYSISFORECAST_PHY_005_001/cmems_mod_ibi_phy_anfc_0.027deg-2D_PT15M-i_202411/"
GLO = "GLOBAL_ANALYSISFORECAST_PHY_001_024/cmems_mod_glo_phy_anfc_merged-uv_PT1H-i_202211/"
# step = grid spacing (degrees lat, lon) used to look for the nearest sea cell; box = lat/lon limits (S, N, W, E).
MODELS = {
    "metoffice": dict(name="Met Office North-West Shelf 1.5km", u=NWS + "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
                      v=NWS + "cur_anfc_1.5km-2D_PT1H-i_202511/vo", z=NWS + "ssh_anfc_1.5km-2D_PT15M-i_202511/zos",
                      step=(0.0135, 0.0303), box=(46.1, 62.7, -16, 10)),
    "ibi": dict(name="Iberia-Biscay-Ireland 2.5km", u=IBI + "uo", v=IBI + "vo", z=IBI + "zos",
                step=(0.0278, 0.0278), box=(26.2, 56.0, -19, 5)),
    "global": dict(name="Global tide currents 8km", u=GLO + "utide", v=GLO + "vtide", z=None,
                   step=(0.0833, 0.0833), box=(-80, 90, -180, 180)),
}
ZOOM, THREADS = 12, 16
SPEEDS = {  # cycles per hour; a month of data can tell these apart
    "M2": .0805114007, "S2": .0833333333, "N2": .0789992488, "MU2": .0776894680, "K1": .0417807462, "O1": .0387306544,
    "M4": .1610228013, "MS4": .1638447340, "MN4": .1595106495, "M6": .2415342020, "2MS6": .2443561347}
M2_HOURS = 12.4206012
_local = threading.local()


def get(url, params=None, tries=4):
    """A page, or None if the service says there is nothing there. Raises IOError when it can't be reached."""
    s = getattr(_local, "s", None)
    if s is None:
        s = _local.s = requests.Session()
    for n in range(tries):
        try:
            r = s.get(url, params=params, timeout=40)
            if r.status_code == 200:
                return r
            if r.status_code in (400, 404):
                return None
        except requests.RequestException:
            pass
        time.sleep(1.5 * 2 ** n)
    raise IOError("no answer from " + url)


def pixel(lat, lon):
    n = 2 ** ZOOM * 256
    x, y = (lon + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
    return dict(TILEROW=int(y // 256), TILECOL=int(x // 256), I=int(x % 256), J=int(y % 256))


def iso(t):
    return datetime.fromtimestamp(t * 3600, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def value(layer, lat, lon, t):
    """One model value: (value or None on land, cell lat, cell lon). t is in hours since 1970."""
    r = get(WMTS, dict(SERVICE="WMTS", VERSION="1.0.0", REQUEST="GetFeatureInfo", LAYER=layer, STYLE="",
                       TILEMATRIXSET="EPSG:3857", TILEMATRIX=ZOOM, **pixel(lat, lon), INFOFORMAT="application/json", TIME=iso(t)))
    try:
        p = r.json()["features"][0]["properties"]
    except (AttributeError, KeyError, IndexError, ValueError):
        return None, None, None
    v = p.get("value")
    return (float(v) if isinstance(v, (int, float)) and math.isfinite(v) else None), p.get("lat"), p.get("lon")


def km(a, b):
    return math.hypot((a[0] - b[0]) * 111.2, (a[1] - b[1]) * 111.2 * math.cos(math.radians((a[0] + b[0]) / 2)))


def bearing(a, b):
    return math.degrees(math.atan2((b[1] - a[1]) * math.cos(math.radians(a[0])), b[0] - a[0])) % 360


def angle(a, b):
    """The angle between two bearings, 0 to 180."""
    return abs((a - b + 180) % 360 - 180)


def in_box(m, lat, lon):
    s, n, w, e = MODELS[m]["box"]
    return s <= lat <= n and w <= lon <= e


def cells(m, lat, lon, t, rings):
    """Cells of a model around a point: [(km away, lat, lon, is sea)], nearest first."""
    dy, dx = MODELS[m]["step"]
    pts = [(lat + i * dy, lon + j * dx) for i in range(-rings, rings + 1) for j in range(-rings, rings + 1)]
    with ThreadPoolExecutor(THREADS) as ex:
        got = list(ex.map(lambda p: value(MODELS[m]["v"], *p, t), pts))
    found = {(round(a, 5), round(o, 5)): v is not None for v, a, o in got if a is not None}
    return sorted((km((lat, lon), c), *c, sea) for c, sea in found.items())


def sample_hours(end, days):
    """Whole hours at an uneven spacing (1 or 2 hours), so the quick shallow-water tides are seen too."""
    start = end - days * 24
    return np.unique((start + np.arange(int(days * 24 / 1.7)) * 1.7).astype(int))


def series(layers, lat, lon, hours):
    """{name: values} for several layers at one place; missing values are nan."""
    jobs = [(layer, h) for layer in layers.values() for h in hours]
    with ThreadPoolExecutor(THREADS) as ex:
        got = list(ex.map(lambda j: value(j[0], lat, lon, int(j[1]))[0], jobs))
    a = np.array([np.nan if g is None else g for g in got]).reshape(len(layers), len(hours))
    return dict(zip(layers, a))


class Tide:
    """A harmonic fit: the regular tide with the weather taken out."""

    def __init__(self, hours, y):
        y = np.asarray(y, float)
        ok = np.isfinite(y)
        if ok.sum() < 120:
            raise ValueError("only %d values" % ok.sum())
        self.t0 = float(np.mean(hours))
        x, y = np.asarray(hours, float)[ok], y[ok]
        a = self._matrix(x)
        self.c = np.linalg.lstsq(a, y, rcond=None)[0]
        self.explained = float(1 - np.var(y - a @ self.c) / np.var(y)) if np.var(y) > 0 else 0.0

    def _matrix(self, t):
        a = np.outer(np.asarray(t, float) - self.t0, 2 * np.pi * np.array(list(SPEEDS.values())))
        return np.hstack([np.ones((len(a), 1)), np.cos(a), np.sin(a)])

    def __call__(self, t):
        """The tide at these hours, without the steady part."""
        return self._matrix(np.atleast_1d(t)) @ self.c - self.c[0]


def highs(tide, start, end):
    """High water times, from a minute-by-minute curve. Of highs within 8 hours of each other (a double high) only the highest counts."""
    t = np.arange(start - 8, end + 8, 1 / 60)
    h = tide(t)
    k = np.flatnonzero((h[1:-1] > h[:-2]) & (h[1:-1] >= h[2:])) + 1
    top = [i for i in k if h[i] >= max(h[j] for j in k if abs(t[j] - t[i]) < 8)]
    return np.array([t[i] for i in top if start <= t[i] < end])


def turns(flow, start, end):
    """Times a stream changes direction: {1: turns to positive, -1: turns to negative}."""
    t = np.arange(start, end, 1 / 60)
    s = np.sign(flow(t))
    i = np.flatnonzero(s[1:] * s[:-1] < 0)
    return {k: t[i[s[i + 1] == k]] for k in (1, -1)}


def gaps(a, b, limit=M2_HOURS / 4):
    """Minutes each time in a is after its nearest time in b (pairs further apart than a quarter tide are left out)."""
    if not len(a) or not len(b):
        return np.array([])
    g = np.array([x - b[np.argmin(abs(b - x))] for x in a])
    return g[abs(g) < limit] * 60


def after_high(times, hw):
    """Hours from high water to each time, wrapped so that one kind of turn always gives similar numbers (-6.2 to +6.2)."""
    if not len(times) or not len(hw):
        return np.array([])
    d = np.array([t - hw[np.argmin(abs(hw - t))] for t in times])
    mid = np.angle(np.mean(np.exp(2j * np.pi * d / M2_HOURS))) / 2 / np.pi * M2_HOURS
    return mid + (d - mid + M2_HOURS / 2) % M2_HOURS - M2_HOURS / 2


def irish(columns, **limits):
    """Rows from the Irish National Tide Gauge Network (Marine Institute, measured every 5 minutes, CC BY 4.0)."""
    ask = "&".join([",".join(columns)] + [quote(v, safe="=") for v in limits.values()])
    r = get(MI + "?" + ask)
    return r.json()["table"]["rows"] if r else []


def irish_gauges():
    since = (datetime.now(timezone.utc) - timedelta(days=2)).strftime("%Y-%m-%dT%H:%M:%SZ")
    rows = irish(["station_id", "latitude", "longitude"], since=f"time>={since}", once="distinct()")
    return [dict(name=n, lat=la, lon=lo, measure="IE:" + n) for n, la, lo in rows]


def gauges():
    """Tide gauges with open data, Environment Agency first: [{name, lat, lon, measure}]."""
    out = []
    for s in get(EA + "/stations", {"type": "TideGauge", "_limit": 300}).json()["items"]:
        ms = s.get("measures") or []
        for m in ms if isinstance(ms, list) else [ms]:
            if "tidal_level" in m["@id"] and isinstance(s.get("lat"), float):
                out.append(dict(name=s["label"], lat=s["lat"], lon=s["long"], measure=m["@id"].rsplit("/", 1)[1]))
                break
    try:
        out += irish_gauges()
    except (IOError, ValueError, KeyError):
        pass  # the British gauges still work when the Irish service is down
    return out


def gauge_readings(measure, days=28):
    """Measured levels as (hours, metres) for the last 28 days (all the Environment Agency keeps)."""
    since = (datetime.now(timezone.utc) - timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%SZ")
    if measure.startswith("IE:"):
        got = irish(["time", "Water_Level_LAT"], station=f'station_id="{measure[3:]}"', since=f"time>={since}")[::3]
    else:
        r = get(f"{EA}/measures/{measure}/readings", {"since": since, "_sorted": "", "_limit": 10000})
        got = [(i["dateTime"], i.get("value")) for i in r.json()["items"]]
    rows = [(datetime.fromisoformat(t.replace("Z", "+00:00")).timestamp() / 3600, v) for t, v in got if isinstance(v, (int, float))]
    a = np.array(sorted(rows)).reshape(-1, 2)
    if len(a):  # drop spikes
        a = a[abs(a[:, 1] - np.median(a[:, 1])) < 12]
    return a[:, 0], a[:, 1]
