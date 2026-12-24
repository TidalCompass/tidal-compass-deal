"""Builds the Rising Tide places (see README.md) from OpenStreetMap data in Overture Maps and names in OS Open Names."""
import csv
import io
import json
import re
import urllib.request
import zipfile
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.fs as fs
import shapely
from pyproj import Transformer
from scipy import ndimage

RELEASE = "2026-12-16.0"
OS_NAMES = "https://api.os.uk/downloads/v1/products/OpenNames/downloads?area=GB&format=CSV&redirect"
BAY_MAX, CLIFF_NEAR = 5000, 150  # metres
NAMED_MAX = 50000  # anything called "Bay" counts up to this width (William, 23 Dec 2026); wider ones are whole coastlines
NAMED = re.compile(r"\bbay\b(?<!^bay)|^bay of\b", re.I)  # "Herne Bay", "Bay of Skaill", but not "Bay Horse"
TO_M = Transformer.from_crs(4326, 27700, always_xy=True)
TO_DEG = Transformer.from_crs(27700, 4326, always_xy=True)
OUT = Path(__file__).parent


def fetch(kind, want, theme="base"):
    s3 = fs.S3FileSystem(anonymous=True, region="us-west-2")
    d = ds.dataset(f"overturemaps-us-west-2/release/{RELEASE}/theme={theme}/type={kind}", filesystem=s3, format="parquet")
    f = pc.field
    box = (f("bbox", "xmin") < 2) & (f("bbox", "xmax") > -11) & (f("bbox", "ymin") < 61) & (f("bbox", "ymax") > 49)
    t = d.to_table(columns=["subtype", "class", "names", "geometry"], filter=box & want)
    names = np.array([(n or {}).get("primary") or "" for n in t["names"].to_pylist()])
    return np.array(t["subtype"].to_pylist()), np.array(t["class"].to_pylist()), shapely.from_wkb(t["geometry"].to_pylist()), names


def os_names():
    """Everything called "Bay" in Great Britain: (name, is a town or village, label x, y, extent)."""
    with urllib.request.urlopen(OS_NAMES) as r:
        z = zipfile.ZipFile(io.BytesIO(r.read()))
    for n in z.namelist():
        if n.startswith("Data/") and n.endswith(".csv"):
            for row in csv.reader(io.TextIOWrapper(z.open(n), "utf-8-sig")):
                town = row[6] == "populatedPlace"
                if (town or row[7] in ("Bay", "Beach", "Sea", "Estuary", "Tidal Water")) and any(NAMED.search(x) for x in (row[2], row[4])):
                    yield row[2], town, float(row[8]), float(row[9]), [float(v) for v in row[12:16]]


def metres(g):
    return shapely.transform(g, lambda a: np.column_stack(TO_M.transform(a[:, 0], a[:, 1])))


def not_france(lon, lat):
    return (lat > 49.1) & ~((lat < 49.9) & (lon > -2.0)) & ~((lat < 50.8) & (lon > 0.9)) & ~((lat < 51.1) & (lon > 1.5))


def shoreline(ocean):
    """The edge of the sea as short pieces (start, end), with the sea on the left."""
    out = []
    polys = shapely.get_parts(ocean[shapely.get_dimensions(ocean) == 2])
    for ring in shapely.get_rings(shapely.orient_polygons(polys)):
        a = shapely.get_coordinates(ring)
        ok = not_france(a[:, 0], a[:, 1]) & (a[:, 0] > -11) & (a[:, 0] < 2) & (a[:, 1] < 61)
        if ok.any():
            q = np.column_stack(TO_M.transform(a[:, 0], a[:, 1]))
            size = np.hypot(*np.diff(q, axis=0).T)
            good = ok[1:] & ok[:-1] & (size > 0) & (size < 2000)  # longer = where the map data is cut into squares at sea
            out.append(np.stack([q[:-1][good], q[1:][good]], 1))
    s = np.concatenate(out)
    n = np.ceil(np.hypot(*(s[:, 1] - s[:, 0]).T) / 60).astype(int)
    i, k = np.repeat(np.arange(len(s)), n), np.concatenate([np.arange(x) for x in n])
    step = ((s[:, 1] - s[:, 0]) / n[:, None])[i]
    a = s[i, 0] + step * k[:, None]
    return a, a + step


def around(x, y, box, mid, left, tree, ocean):
    """The shoreline inside the box that the bay's own water touches, so not the far side of a headland or up a river."""
    x0, y0, x1, y1 = box
    i = tree.query(shapely.box(*box))
    if not len(i):
        return i
    if not shapely.contains_xy(ocean.geometries[ocean.query(shapely.points(x, y))], x, y).any():  # the label is on land: start from the sea at the nearest shore
        near = i[np.argmin(np.hypot(*(mid[i] - (x, y)).T))]
        if np.hypot(*(mid[near] - (x, y))) > 1000:
            return i[:0]
        x, y = mid[near] + left[near] * 60
    cell = max(30, max(x1 - x0, y1 - y0) / 100)

    def at(p):
        return tuple(((np.atleast_2d(p) - (x0 - cell, y0 - cell)) // cell).astype(int).T)

    size = tuple(np.add(at((x1, y1)), 2).ravel())
    open_ = np.ones(size, bool)
    for k in (-25, 0, 25):
        c = np.clip(at(mid[i] + np.column_stack([left[i][:, 1], -left[i][:, 0]]) * k), 0, np.array(size)[:, None] - 1)
        open_[tuple(c)] = False
    parts, _ = ndimage.label(open_)
    here = np.argwhere(open_)
    s = here[np.argmin(np.hypot(*(here - np.column_stack(at((x, y)))).T))]
    sea = ndimage.binary_dilation(parts == parts[tuple(s)], np.ones((3, 3)))
    return i[sea[at(mid[i])]]


def main():
    f = pc.field
    sub, cls, geo, name = fetch("water", (f("class") == "bay") | (f("subtype") == "ocean"))
    cliffs = metres(fetch("land", f("class") == "cliff")[2])
    a, b = shoreline(geo[sub == "ocean"])
    xy = (a + b) / 2
    left = np.column_stack([-(b - a)[:, 1], (b - a)[:, 0]]) / np.maximum(np.hypot(*(b - a).T), 1e-6)[:, None]
    mid = shapely.points(xy)
    keep = np.zeros(len(mid), bool)
    keep[np.unique(shapely.STRtree(cliffs).query(mid, predicate="dwithin", distance=CLIFF_NEAR)[0])] = True
    shore = shapely.STRtree(mid)
    sea = shapely.STRtree(sea_areas := metres(shapely.get_parts(geo[(sub == "ocean") & (shapely.get_dimensions(geo) == 2)])))
    shapely.prepare(sea_areas)
    wide = set()
    os_rows = list(os_names())
    for n, town, x, y, (x0, y0, x1, y1) in os_rows:
        if town:
            keep[shore.query(shapely.box(x0 - 300, y0 - 300, x1 + 300, y1 + 300))] = True
        elif max(x1 - x0, y1 - y0) > NAMED_MAX:
            wide.add(n)
        else:
            keep[around(x, y, (x0, y0, x1, y1), xy, left, shore, sea)] = True
    bay = cls == "bay"
    for n, g in zip(name[bay], metres(geo[bay])):
        named = bool(NAMED.search(n))
        if shapely.get_dimensions(g) == 2:
            x0, y0, x1, y1 = g.bounds
            if max(x1 - x0, y1 - y0) <= BAY_MAX:
                keep[shore.query(g, predicate="dwithin", distance=60)] = True
            elif named and max(x1 - x0, y1 - y0) <= NAMED_MAX:  # the same, but quick for a big shape
                shapely.prepare(g)
                i = shore.query(g)
                i = i[shapely.contains_xy(g, *(xy[i] + left[i] * 60).T)]
                keep[i] = True
                if len(i) * 50 < max(x1 - x0, y1 - y0):  # drawn out on the water (Dublin Bay): reach in to its shore
                    p = shapely.centroid(g)
                    d = shapely.distance(p, mid[shore.nearest(p)])
                    keep[around(p.x, p.y, (x0 - d, y0 - d, x1 + d, y1 + d), xy, left, shore, sea)] = True
            elif named:
                wide.add(str(n))
        else:
            p = shapely.centroid(g)
            d = shapely.distance(p, mid[shore.nearest(p)])
            if d <= 1500:
                keep[shore.query(p, predicate="dwithin", distance=max(250, 1.6 * d))] = True
            elif named and d <= 6000 and n not in wide:
                r = 1.6 * d
                keep[around(p.x, p.y, (p.x - r, p.y - r, p.x + r, p.y + r), xy, left, shore, sea)] = True
    towns = fetch("division", f("country").isin(["GB", "IE", "IM", "JE", "GG"]), "divisions")
    for n, g in zip(towns[3], metres(towns[2])):
        if NAMED.search(n):
            keep[shore.query(g, predicate="dwithin", distance=800)] = True
    print("Too wide:", sorted(wide))
    pieces = shapely.linestrings(np.stack([a[keep], b[keep]], 1).reshape(-1, 2), indices=np.repeat(np.arange(keep.sum()), 2))
    lines = shapely.simplify(shapely.get_parts(shapely.line_merge(shapely.multilinestrings(pieces), directed=True)), 15)
    tiles = {}
    for line in lines:
        c = shapely.get_coordinates(line)
        lon, lat = TO_DEG.transform(c[:, 0], c[:, 1])
        p = np.round(np.column_stack([lat, lon]) * 1e4).astype(int)
        p = p[np.r_[True, (np.diff(p, axis=0) != 0).any(1)]]
        if len(p) > 1:
            flat = np.vstack([p[:1], np.diff(p, axis=0)]).ravel().tolist()
            for key in {(int(y // 5000), int(x // 5000)) for y, x in p}:
                tiles.setdefault(key, []).append(flat)
    for old in OUT.glob("*.json"):
        old.unlink()
    for (y, x), v in tiles.items():
        (OUT / f"{y}_{x}.json").write_text(json.dumps(v, separators=(",", ":")))
    print(f"{len(lines)} stretches, {shapely.length(lines).sum() / 1000:.0f}km, {len(tiles)} squares")


if __name__ == "__main__":
    main()
