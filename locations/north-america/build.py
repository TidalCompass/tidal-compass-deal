"""beaches/<key>.js for each US and Canadian beach + beaches/list-na.js. python3 locations/north-america/build.py <data folder>

Data folder (shared project files, us-canada-beaches): beaches.json (list, tide station, checks), geo.json (position, facing, map),
wavcell.json (nearest sea cell of the global wave model), harm.json (Canadian tides, from harm.mjs), levels.json (made here from NOAA)."""
import json
import math
import os
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import tides as td  # noqa: E402

APP = os.path.join(HERE, "..", "..")
DATA = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/us-canada-beaches"
load = lambda f: json.load(open(os.path.join(DATA, f)))
FT = 3.28084
ZONES = {"Alabama": "Chicago", "Texas": "Chicago", "California": "Los_Angeles", "Oregon": "Los_Angeles", "Washington": "Los_Angeles",
         "Newfoundland": "St_Johns", "Nova Scotia": "Halifax", "British Columbia": "Vancouver"}
ZONE = {"destin": "America/Chicago", "pensacola-beach": "America/Chicago"}
# Stations with hourly tides on the open water beside the beach, instead of the nearest one up a river.
STATION = {"revere-beach": "8443187", "alki-beach": "9447130"}
# Behind headlands, inside a bay or a strait: no ocean surf to speak of, so no rip current strip.
SHELTERED = {"aquatic-park-sf", "alki-beach", "willows-beach", "parksville-beach", "english-bay", "kitsilano-beach", "white-rock"}
# A stream runs here even though the model's cell beside the beach is slow (San Francisco Bay's tides pour past just outside the cove).
STREAM = {"aquatic-park-sf": "There are strong tidal streams just outside the cove, in San Francisco Bay, but we haven't been able to check their times, so they aren't confirmed yet."}
LANDMARKS = {"santa-cruz": [[90, -560, "Santa Cruz Wharf", "pier"]], "santa-barbara": [[690, -560, "Stearns Wharf", "pier", "l"]]}
DROP = {"Pier 47", "Fuel Pier"}


def get(url):
    for _ in range(4):
        try:
            return json.load(urllib.request.urlopen(url, timeout=40))
        except OSError:
            continue
    raise SystemExit("No answer: " + url)


def noaa(sid):
    """A month of high and low waters: average level, biggest daily range, highs a day, how uneven they are, and the station's name."""
    p = get("https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?datum=MLLW&time_zone=gmt&units=metric&format=json&product=predictions"
            f"&interval=hilo&begin_date=20261125&end_date=20261224&station={sid}")["predictions"]
    ps = [(datetime.strptime(x["t"], "%Y-%m-%d %H:%M").replace(tzinfo=timezone.utc).timestamp() / 3600, float(x["v"]), x["type"] == "H") for x in p]
    return kind(ps)


def kind(ps):
    hi, lo = [x[1] for x in ps if x[2]], [x[1] for x in ps if not x[2]]
    mid = lambda v: sorted(v)[len(v) // 2]
    mean = sum(hi) / len(hi) - sum(lo) / len(lo)
    uneven = max(mid([abs(a - b) for a, b in zip(v, v[1:])]) for v in (hi, lo)) / mean
    return dict(level=round((sum(hi) / len(hi) + sum(lo) / len(lo)) / 2, 2), range=max(abs(a[1] - b[1]) for a, b in zip(ps, ps[1:])),
                highs=len(hi) / ((ps[-1][0] - ps[0][0]) / 24), uneven=uneven)


def harmonic(h):
    t0 = datetime(2027, 10, 1, tzinfo=timezone.utc).timestamp() / 3600
    s = datetime(2027, 6, 1, tzinfo=timezone.utc).timestamp() / 3600
    f = lambda t: h["cd0"] + sum((a + g * (t - t0) / 8766) * math.cos(math.radians(p + w * (t - t0))) for w, a, p, g in h["harm"])
    v = [f(s + i / 10) for i in range(29 * 240)]
    return kind([(s + i / 10, v[i], v[i] > v[i - 1]) for i in range(1, len(v) - 1) if (v[i] - v[i - 1]) * (v[i + 1] - v[i]) <= 0])


def size(m, us):
    if us:
        f = m * FT
        return f"about {round(f * 2) / 2:g} feet" if f < 4 else f"about {round(f)} feet"
    return f"about {round(m * 2) / 2:g} metres"


def entry(b, g, wave, harm, info):
    us, k = b["cc"] == "US", b["key"]
    name = b["name"].split(", ")[0]
    label = f"{b['name']}, {b['area']}, {'USA' if us else 'Canada'}"
    zone = ZONE.get(k) or ("Pacific/Honolulu" if b["area"] == "Hawaii" else "America/" + ZONES.get(b["area"], "New_York"))
    unsure = k in STREAM or b["stream"] in ("real", "some") or b["peak"] >= 0.25
    far = f"{b['km'] / 1.609344:.0f} miles" if us else f"{b['km']:.0f}km"
    station = b["station"].title().replace("(Ocean)", "").strip() if b["station"].isupper() or k in STATION else b["station"]
    station = {"PADRE ISLAND (south end)": "Padre Island (south end)", "Springmaid Pier, Myrtle beach": "Springmaid Pier, Myrtle Beach"}.get(station, station)
    near = f" ({far} from the beach)" if b["km"] >= 3 else ""
    e = dict(key=k, name=name, place=b["name"], area=f"{b['area']}, {'USA' if us else 'Canada'}", label=label, country=b["cc"], units="imperial" if us else "metric",
             hidden=True, zone=zone, lat=g["lat"], lon=g["lon"], faces=g["faces"], streams=False)
    if unsure:
        e["streamsUnsure"] = True
        e["noStreams"] = "not shown. " + STREAM.get(k, "There is a stream here, but only one forecast model covers it and we haven't been able to check its times, so they aren't confirmed yet.")
    else:
        e["almostNone"] = True
        e["noStreams"] = "almost none. NOAA's ocean model shows hardly any stream along this beach. It can be much stronger near inlets, harbour mouths and headlands."
    if b["src"] == "NOAA":
        e["noaa"], e["station"] = b["sid"], f"{b['sid']}, {station}{near}"
    else:
        e["harm"], e["station"] = harm["harm"], station.replace("St Johns", "St John's") + near
    e["level"] = info["level"] if b["src"] == "NOAA" else harm["cd0"]
    e["springs"] = size(info["range"], us)
    if info["highs"] < 1.5:
        e["tides"] = "once"
    elif info["uneven"] > 0.55:
        e["tides"] = "uneven"
    e["rip"] = k not in SHELTERED
    e["cell"] = "TILEROW={TILEROW}&TILECOL={TILECOL}&I={I}&J={J}".format(**td.pixel(*wave["q"]))
    e["notSurf"] = f"Surf reports for {name} aren't in the beta yet."
    m = dict(g["map"])
    m["lm"] = [x for x in m.get("lm", []) if x[2] not in DROP] + LANDMARKS.get(k, [])
    e["map"] = m
    return e


if __name__ == "__main__":
    B = sorted((b for b in load("beaches.json") if b["tide_ok"]), key=lambda b: b["order"])
    G, W, H = load("geo.json"), load("wavcell.json"), load("harm.json")
    G = {g["key"]: g for g in (G if isinstance(G, list) else G.values())}
    for b in B:
        if b["key"] in STATION:
            b["sid"], b["station"], b["km"] = STATION[b["key"]], {"revere-beach": "Lynn Harbor", "alki-beach": "Seattle"}[b["key"]], {"revere-beach": 5, "alki-beach": 6}[b["key"]]
    with ThreadPoolExecutor(6) as ex:
        info = dict(zip([b["key"] for b in B], ex.map(lambda b: noaa(b["sid"]) if b["src"] == "NOAA" else harmonic(H[b["key"]]), B)))
    out = []
    for b in B:
        e = entry(b, G[b["key"]], W[b["key"]], H.get(b["key"]), info[b["key"]])
        note = "stream times not confirmed" if e.get("streamsUnsure") else "almost no tidal stream"
        with open(f"{APP}/beaches/{e['key']}.js", "w") as f:
            f.write(f"// {e['label']}: hidden, {note}. Built by locations/north-america/build.py; see beaches/README.md.\nwindow.TC_ENTRY = "
                    + json.dumps(e, ensure_ascii=False, separators=(",", ":")) + ";\n")
        out.append([e["key"], e["label"], round(e["lat"], 4), round(e["lon"], 4)])
        i = info[e["key"]]
        print(e["key"], e["zone"], "|", e["station"], "|", e["springs"], e.get("tides", "-"), e["level"], f"{i['highs']:.2f} {i['uneven']:.2f}", "unsure" if e.get("streamsUnsure") else "")
    # Wrightsville Beach (in app.js, already open to everyone) keeps its place in the list, going south after Nags Head.
    n = [x[0] for x in out].index("nags-head") + 1
    out.insert(n, ["wrightsville", "Wrightsville Beach, North Carolina, USA", 34.2128, -77.7893])
    with open(f"{APP}/beaches/list-na.js", "w") as f:
        f.write("// US and Canadian beaches, clockwise from Maine: key, label, position. Hidden: loaded only when NA_OPEN is true in app.js, or with ?na=1.\n"
                "// Built by locations/north-america/build.py.\nwindow.TC_LIST_NA = [\n" + ",\n".join("  " + json.dumps(x, ensure_ascii=False) for x in out) + "\n];\n")
    print(len(out) - 1, "built")
