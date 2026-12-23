"""The location checker: takes the next beaches in queue.json through the same steps every time and writes one result file each.

    python locations/check.py --out results --minutes 50     next beaches in the queue
    python locations/check.py --out results --only deal      one beach, now

The steps and pass marks are explained in README.md. Nothing here changes the app: a beach is only added after William signs it off.
"""
import argparse
import hashlib
import json
import math
import time
from datetime import datetime, timezone
from pathlib import Path

import numpy as np

import tides as td

HERE = Path(__file__).parent
VERSION = 1            # raise this when the method changes, so every beach is checked again
WINDOW = 28            # days in each test window (the measured gauges keep 28)
RECHECK_DAYS = 30
KNOTS = 1.9438
AGREE, NEAR = 30, 60   # minutes: two sources agree on slack water / are only roughly alike
COMPASS = {n: i * 22.5 for i, n in enumerate("N NNE NE ENE E ESE SE SSE S SSW SW WSW W WNW NW NNW".split())}
REACH = {"metoffice": 3, "ibi": 5, "global": 12}   # km: how far off each model's nearest sea cell may be


def step(name, state, text):
    """One line of the checklist. state: pass, look (needs a person or more evidence) or fail."""
    return dict(name=name, state=state, text=text)


def grade(x, good, ok):
    return "pass" if x <= good else "look" if x <= ok else "fail"


def words(bearing):
    return min(COMPASS, key=lambda n: td.angle(COMPASS[n], bearing))


def clock(h):
    """Hours after high water as HW-2h09 / HW+3h50."""
    m = round(abs(h) * 60)
    return "HW%s%dh%02d" % ("-" if h < 0 else "+", m // 60, m % 60)


def mins(x):
    return "%d min %s" % (abs(round(x)), "later" if x >= 0 else "earlier")


class Stream:
    """The regular tidal stream at one model cell, along the line it mostly runs."""

    def __init__(self, model, lat, lon, hours, left, level=True):
        m = td.MODELS[model]
        layers = {k: m[k] for k in "uvz" if m[k] and (level or k != "z")}
        d = td.series(layers, lat, lon, hours)
        self.u, self.v = td.Tide(hours, d["u"]), td.Tide(hours, d["v"])
        self.start, self.end = hours[0], hours[-1]
        t = np.arange(self.start, self.end, 0.25)
        u, v = self.u(t), self.v(t)
        w, e = np.linalg.eigh(np.cov(u, v))
        self.axis = e[:, 1]
        self.bearing = math.degrees(math.atan2(*self.axis)) % 360
        if td.angle(self.bearing, left) > 90:      # positive = to your left as you look out to sea
            self.axis, self.bearing = -self.axis, (self.bearing + 180) % 360
        self.round = float(math.sqrt(max(w[0], 0) / w[1])) if w[1] > 0 else 1.0   # 0 = back and forth, 1 = goes round in a circle
        s = self.flow(t)
        self.peak = {1: float(np.percentile(s, 98)), -1: float(-np.percentile(s, 2))}
        parts = np.var(u), np.var(v)
        self.explained = float((self.u.explained * parts[0] + self.v.explained * parts[1]) / max(sum(parts), 1e-9))
        self.turns = td.turns(self.flow, self.start, self.end)
        self.high = td.highs(td.Tide(hours, d["z"]), self.start, self.end) if "z" in d else None

    def flow(self, t):
        return self.u(t) * self.axis[0] + self.v(t) * self.axis[1]


def compare(ours, theirs):
    """Minutes our turns are after theirs, for both turns: {1: .., -1: ..}, or None if they can't be paired up."""
    out = {}
    for k in (1, -1):
        g = td.gaps(ours[k], theirs[k])
        if len(g) < len(ours[k]) / 2:
            return None
        out[k] = float(np.median(g))
    return out


class Gauge:
    """High water measured at an Environment Agency tide gauge over the test window."""
    _list, _seen = None, {}

    @classmethod
    def pick(cls, lat=None, lon=None, name=None):
        if cls._list is None:
            cls._list = td.gauges()
        near = cls._list if name is None else [g for g in cls._list if g["name"].lower() == name.lower()]
        for g in sorted(near, key=lambda g: td.km((lat, lon), (g["lat"], g["lon"])) if lat is not None else 0)[:4]:
            got = cls._seen.get(g["measure"])
            if got is None:
                try:
                    got = cls(g)
                except (ValueError, IOError, AttributeError):
                    got = False
                cls._seen[g["measure"]] = got
            if got:
                return got
        return None

    def __init__(self, g):
        self.name, self.at = g["name"], (g["lat"], g["lon"])
        t, y = td.gauge_readings(g["measure"], WINDOW + 1)
        self.tide = td.Tide(t, y)
        if self.tide.explained < 0.85 or t[-1] - t[0] < 20 * 24:
            raise ValueError("unsteady gauge")

    def high(self, start, end):
        return td.highs(self.tide, start, end)


def check(loc, evidence):
    steps, out = [], dict(key=loc["key"], name=loc["name"], area=loc.get("area"), version=VERSION)
    here = (loc["lat"], loc["lon"])
    faces, left = loc.get("faces"), None
    out["place"] = {k: loc.get(k) for k in ("lat", "lon", "beach", "faces", "stream_at")}

    # 1. The place: is this the right beach, and which way does it look?
    if faces is None:
        steps.append(step("Beach and facing", "fail", "No beach found on the map near the town. It needs a position before it can be checked."))
        return finish(out, steps, "stopped")
    left = (faces - 90) % 360
    wide = loc.get("faces_wide")
    if loc.get("place_ok"):
        steps.append(step("Beach and facing", "pass", f"Looks {words(faces)} ({faces}°). {loc['place_ok']}"))
    else:
        d = td.angle(faces, wide) if wide is not None else 180
        closed = loc.get("sea", 1) < 0.3
        name = loc.get("beach") or "the town beach (no name on the map)"
        steps.append(step("Beach and facing", "pass" if d <= 30 and not closed else "look",
                          f"Picked {name}. The coastline looks {words(faces)} ({faces}°) close in" + (f" and {words(wide)} ({wide}°) over 2km." if wide is not None else ".")
                          + (" The beach is tucked in, so the position needs a person to look." if d > 30 or closed else "")))

    # 2. The Met Office model: the nearest sea cell (or the next best model outside its area).
    now = int(time.time() // 3600)
    hours = td.sample_hours(now - 2, WINDOW)
    at = tuple(loc.get("stream_at") or here)
    main = next(m for m in td.MODELS if td.in_box(m, *here))
    found = {}
    for m in td.MODELS:
        if td.in_box(m, *here):
            sea = [c for c in td.cells(m, *at, now - 24, 1 if m == "global" else 3) if c[3]]
            if sea and sea[0][0] <= REACH[m] * (2 if m == main else 1):
                found[m] = sea
    if main not in found:
        steps.append(step("Model reach", "fail", f"{td.MODELS[main]['name']} has no sea cell close enough to this beach, so tidal streams stay hidden."))
        return finish(out, steps, "stopped")
    away, clat, clon, _ = found[main][0]
    ours = Stream(main, clat, clon, hours, left)
    steps.append(step("Model reach", grade(away, REACH[main], 2 * REACH[main]),
                      f"{td.MODELS[main]['name']}: nearest sea cell is {away:.1f}km from the {'stream point' if loc.get('stream_at') else 'beach'}."
                      " Close to the beach the stream can turn earlier than this."))
    peak = max(ours.peak.values())
    px = td.pixel(clat, clon)
    out["app"] = dict(model=main, cell="&".join(f"{k}={v}" for k, v in px.items()), lat=clat, lon=clon, faces=faces,
                      left=words(ours.bearing), right=words(ours.bearing + 180), vmax=round(peak, 2), axis=round(ours.bearing),
                      streams=peak >= 0.15)
    out["speed"] = dict(left=round(ours.peak[1] * KNOTS, 1), right=round(ours.peak[-1] * KNOTS, 1))

    if peak < 0.15:   # under about 0.3 knots: nothing worth drawing, as at Llançà
        second = next((m for m in ("ibi", "global") if m in found and m != main), None)
        other = max(Stream(second, *found[second][0][1:3], hours, left, False).peak.values()) if second else None
        weak = other is None or other < 0.15
        steps.append(step("Tidal streams", "pass" if weak and other is not None else "look",
                          f"Strongest tidal stream is only {peak * KNOTS:.2f}kn" + (f" ({other * KNOTS:.2f}kn in a second model)" if other is not None else "")
                          + (", too weak to show. Leave streams off here." if weak else ", but the second model is stronger.")))
        return finish(out, steps, "nostreams")

    off = min(td.angle(ours.bearing, left), 180 - td.angle(ours.bearing, left))
    steps.append(step("Stream runs along the beach", grade(off, 35, 60),
                      f"The stream runs {words(ours.bearing)} and {words(ours.bearing + 180)}, {round(off)}° off the line of the beach."))
    good = ours.explained >= 0.8 and ours.round <= 0.35
    steps.append(step("Regular tide", "pass" if good else "look" if ours.explained >= 0.6 and ours.round <= 0.6 else "fail",
                      f"The regular tide explains {ours.explained:.0%} of the stream; the rest is weather."
                      + ("" if ours.round <= 0.35 else " The stream swings round instead of stopping, so there is no clean slack water.")))

    # 3. High water: is the model's clock right? Tested against the nearest measured tide gauge.
    gauge = Gauge.pick(*here)
    shift, hw = 0.0, ours.high
    miles = td.km(here, gauge.at) if gauge else None
    if gauge and miles <= 80 and td.MODELS[main]["z"]:
        near = [c for c in td.cells(main, *gauge.at, now - 24, 2) if c[3]]
        if near:
            z = td.Tide(hours, td.series({"z": td.MODELS[main]["z"]}, *near[0][1:3], hours)["z"])
            g = td.gaps(td.highs(z, hours[0], hours[-1]), gauge.high(hours[0], hours[-1]))
            if len(g):
                shift = float(np.median(g))
                steps.append(step("High water v measured", grade(abs(shift), 15, 30) if miles <= 50 else "look",
                                  f"At the {gauge.name} tide gauge ({miles:.0f}km away) the model's high water is {mins(shift)} than measured, over {len(g)} tides."))
                out["gauge"] = dict(name=gauge.name, km=round(miles), model_minus_measured=round(shift))
    if "gauge" not in out:
        steps.append(step("High water v measured", "look", "No open tide gauge close enough to test the model's high water."))
    # Published high water for this beach, given as minutes after a port that has a gauge, becomes the clock we quote slack against.
    basis = "the model's high water here"
    for e in evidence:
        if e["kind"] == "high_water":
            port = Gauge.pick(name=e["port"])
            if port:
                hw = port.high(hours[0], hours[-1]) + e["minutes"] / 60
                g = td.gaps(ours.high, hw)
                d = float(np.median(g)) if len(g) else 999.0
                basis = f"published high water here ({e['port']} {e['minutes']:+d} min)"
                steps.append(step("High water v tide table", grade(abs(d), 15, 30), f"The model's high water here is {mins(d)} than {basis}. {e['source']}."))
                break
    else:
        steps.append(step("High water v tide table", "look", "No published high water for this beach added yet."))

    # 4. Slack water against high water.
    rel = {k: td.after_high(ours.turns[k], hw) for k in (1, -1)}
    names = {1: words(ours.bearing), -1: words(ours.bearing + 180)}
    out["slack"] = [dict(to=names[k], after_hw=round(float(np.mean(rel[k])), 2), earliest=round(float(rel[k].min()), 2), latest=round(float(rel[k].max()), 2),
                         text=clock(float(np.mean(rel[k])))) for k in (1, -1)]
    out["basis"] = basis

    # 5. The same sum half a year earlier: does it give the same answer?
    half = hours - 182 * 24
    try:
        then = Stream(main, clat, clon, half, left)
        own = {k: np.mean(td.after_high(ours.turns[k], ours.high)) for k in (1, -1)}
        d = max(abs(own[k] - np.mean(td.after_high(then.turns[k], then.high))) * 60 for k in (1, -1))
        steps.append(step("Same answer in another season", grade(d, 15, 30), f"Repeated for a month half a year earlier: slack water moved by up to {round(d)} min against high water."))
    except ValueError:
        steps.append(step("Same answer in another season", "look", "The model's older data could not be read."))

    # 6. Next door: if slack changes quickly from cell to cell, the exact spot matters.
    worst, n = 0, 0
    for c in found[main][1:]:
        if c[0] - away > 4 or n == 2:
            break
        n += 1
        g = compare(ours.turns, Stream(main, c[1], c[2], hours, left, False).turns)
        worst = max([worst] + [abs(x) for x in g.values()]) if g else 999
    if n:
        steps.append(step("Steady along the coast", "pass" if worst <= 30 else "look",
                          f"Slack water at the {n} nearest cells is " + ("a different pattern altogether." if worst == 999 else f"within {round(worst)} min of this one.")))

    # 7. The cross-check: every other source, as minutes our slack water is after theirs.
    cross = []

    def add(kind, name, diff, link=None):
        w = max(abs(round(x)) for x in diff.values()) if diff else None
        verdict = "no match" if w is None else "agrees" if w <= AGREE else "roughly" if w <= NEAR else "disagrees"
        cross.append(dict(kind=kind, name=name, link=link, verdict=verdict, minutes={names[k]: round(v) for k, v in diff.items()} if diff else None))

    for m in found:
        if m != main:
            add("model", td.MODELS[m]["name"], compare(ours.turns, Stream(m, *found[m][0][1:3], hours, left, False).turns))
    for e in evidence:
        if e["kind"] == "high_water":
            continue
        base = hw if e["port"] == "here" else (lambda p: p and p.high(hours[0], hours[-1]))(Gauge.pick(name=e["port"]))
        if base is None:
            continue
        theirs = {}
        for t in e["turns"]:
            theirs[1 if td.angle(COMPASS[t["to"]], ours.bearing) < 90 else -1] = base + t["after_hw"]
        diff = {k: float(np.median(td.gaps(ours.turns[k], v))) for k, v in theirs.items() if len(td.gaps(ours.turns[k], v)) >= len(ours.turns[k]) / 2}
        add(e["kind"], e["source"], diff if len(diff) == len(theirs) else None, e.get("link"))
    out["cross"] = cross
    yes = [c for c in cross if c["verdict"] == "agrees"]
    real = [c for c in cross if c["kind"] != "model"]
    against = [c for c in real if c["verdict"] in ("disagrees", "no match")]
    if against:
        state, tail = "fail", " A non-model source disagrees, so streams stay hidden until that is settled."
    elif any(c["kind"] == "local" and c not in yes for c in real):
        state, tail = "look", " Local knowledge differs by more than that. Local knowledge wins, so this needs settling with the person who gave it."
    elif len(yes) >= 2 and any(c["kind"] != "model" for c in yes):
        state, tail = "pass", ""
    else:
        state = "look"
        tail = " Needs a published guide, a measured current or local knowledge that agrees." if not any(c in yes for c in real) else " Needs one more source that agrees."
    steps.append(step("Slack water double-checked", state, f"{len(yes)} of {len(cross)} other sources agree with the model within {AGREE} minutes on both turns." + tail))
    return finish(out, steps, "stopped" if state == "fail" else None)


def finish(out, steps, status):
    """The overall answer: checked, waiting (something needs a person or more evidence), stopped, or nostreams."""
    states = {s["state"] for s in steps}
    if status is None or status == "nostreams":
        status = "stopped" if "fail" in states else "waiting" if "look" in states else status or "checked"
    out.update(steps=steps, status=status, at=datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))
    return out


def stamp(loc, evidence):
    return hashlib.sha1(json.dumps([VERSION, loc, evidence], sort_keys=True).encode()).hexdigest()[:12]


def due(queue, evidence, folder):
    """Beaches to check: never checked, then changed inputs or an unfinished run, then results over a month old."""
    new, changed, old = [], [], []
    for loc in queue:
        f = folder / (loc["key"] + ".json")
        if not f.exists():
            new.append(loc)
            continue
        r = json.loads(f.read_text())
        age = (time.time() - datetime.fromisoformat(r["at"].replace("Z", "+00:00")).timestamp()) / 86400
        if r.get("stamp") != stamp(loc, evidence.get(loc["key"], [])):
            changed.append(loc)
        elif r["status"] == "error" and age > 0.2:
            old.insert(0, loc)
        elif age > RECHECK_DAYS:
            old.append(loc)
    return changed + new + old


def summary(queue, folder, signed):
    """The one file the progress page reads."""
    rows = []
    for loc in queue:
        f = folder / (loc["key"] + ".json")
        r = json.loads(f.read_text()) if f.exists() else {}
        rows.append(dict(key=loc["key"], name=loc["name"], area=loc.get("area"), status=r.get("status", "queued"), at=r.get("at"),
                         signed=signed.get(loc["key"]), slack=r.get("slack"), looks=[s["name"] for s in r.get("steps", []) if s["state"] != "pass"]))
    body = dict(at=datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"), rows=rows)
    (folder / "index.json").write_text(json.dumps(body, ensure_ascii=False, separators=(",", ":")))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--out", default="results")
    p.add_argument("--minutes", type=float, default=50)
    p.add_argument("--only")
    a = p.parse_args()
    folder = Path(a.out)
    folder.mkdir(parents=True, exist_ok=True)
    queue = json.loads((HERE / "queue.json").read_text())["beaches"]
    known = json.loads((HERE / "evidence.json").read_text())
    evidence, signed = known["beaches"], known["signed_off"]
    todo = [q for q in queue if q["key"] in a.only.split(",")] if a.only else due(queue, evidence, folder)
    began, fails = time.time(), 0
    print(len(todo), "to check")
    for loc in todo:
        if time.time() - began > a.minutes * 60 or fails >= 3:
            break
        t, ev = time.time(), evidence.get(loc["key"], [])
        try:
            r = check(loc, ev)
            fails = 0
        except (IOError, ValueError) as e:   # a data service is down: say so, try again on a later run
            fails += 1
            r = finish(dict(key=loc["key"], name=loc["name"], area=loc.get("area")), [step("Data", "look", f"Could not finish: {e}. It will be tried again.")], "error")
        r["stamp"] = stamp(loc, ev)
        (folder / (loc["key"] + ".json")).write_text(json.dumps(r, ensure_ascii=False, indent=1))
        summary(queue, folder, signed)
        print(loc["key"], r["status"], round(time.time() - t), "s", flush=True)
    summary(queue, folder, signed)


if __name__ == "__main__":
    main()
