"""Builds the Flood Tide places (see README.md) from OpenStreetMap data in Overture Maps."""
import json
from pathlib import Path

import numpy as np
import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.fs as fs
import shapely
from pyproj import Transformer

RELEASE = "2026-12-16.0"
BAY_MAX, CLIFF_NEAR = 5000, 150  # metres
# Places the map has no bay or cliff for, added from local knowledge: all the shoreline in a box (south, west, north, east).
LOCAL = {
    "Sandwich Bay, Kent": (51.255, 1.36, 51.312, 1.40),  # William, 23 Dec 2026
}
TO_M = Transformer.from_crs(4326, 27700, always_xy=True)
TO_DEG = Transformer.from_crs(27700, 4326, always_xy=True)
OUT = Path(__file__).parent


def fetch(kind, want):
    s3 = fs.S3FileSystem(anonymous=True, region="us-west-2")
    d = ds.dataset(f"overturemaps-us-west-2/release/{RELEASE}/theme=base/type={kind}", filesystem=s3, format="parquet")
    f = pc.field
    box = (f("bbox", "xmin") < 2) & (f("bbox", "xmax") > -11) & (f("bbox", "ymin") < 61) & (f("bbox", "ymax") > 49)
    t = d.to_table(columns=["subtype", "class", "geometry"], filter=box & want)
    return np.array(t["subtype"].to_pylist()), np.array(t["class"].to_pylist()), shapely.from_wkb(t["geometry"].to_pylist())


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


def main():
    f = pc.field
    sub, cls, geo = fetch("water", (f("class") == "bay") | (f("subtype") == "ocean"))
    cliffs = metres(fetch("land", f("class") == "cliff")[2])
    a, b = shoreline(geo[sub == "ocean"])
    mid = shapely.points((a + b) / 2)
    keep = np.zeros(len(mid), bool)
    keep[np.unique(shapely.STRtree(cliffs).query(mid, predicate="dwithin", distance=CLIFF_NEAR)[0])] = True
    shore = shapely.STRtree(mid)
    for g in metres(geo[cls == "bay"]):
        if shapely.get_dimensions(g) == 2:
            x0, y0, x1, y1 = g.bounds
            if max(x1 - x0, y1 - y0) <= BAY_MAX:
                keep[shore.query(g, predicate="dwithin", distance=60)] = True
        else:
            p = shapely.centroid(g)
            d = shapely.distance(p, mid[shore.nearest(p)])
            if d <= 1500:
                keep[shore.query(p, predicate="dwithin", distance=max(250, 1.6 * d))] = True
    lon, lat = TO_DEG.transform(*((a + b) / 2).T)
    for s, w, n, e in LOCAL.values():
        keep |= (lat > s) & (lat < n) & (lon > w) & (lon < e)
    pieces = shapely.linestrings(np.stack([a[keep], b[keep]], 1).reshape(-1, 2), indices=np.repeat(np.arange(keep.sum()), 2))
    lines = shapely.get_parts(shapely.simplify(shapely.line_merge(shapely.multilinestrings(pieces), directed=True), 15))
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
