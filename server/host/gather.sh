#!/usr/bin/env bash
# Puts everything the app downloads into one folder, ready for our own host: gather.sh <out folder> (run from the repo root).
# Stops with an error rather than publish a half-empty host.
set -euo pipefail
out=$1; repo=${REPO_URL:-https://github.com/tidalcompass/tidal-compass-deal.git}; tmp=$(mktemp -d)
git clone -q --depth 1 -b forecast-data "$repo" "$tmp/fc"
git clone -q --depth 1 -b water-live "$repo" "$tmp/water"
mkdir -p "$out/water"
cp -r "$tmp/fc/v1" "$out/v1"
cp "$tmp/water/scotland.json" "$out/water/"
mkdir -p "$out/flood" && cp flood/*.json "$out/flood/"
cp server/host/_headers server/host/404.html "$out/"
python3 - "$out" <<'PY'
import glob, json, sys
out = sys.argv[1]
n = 0
for p in glob.glob(out + "/*/*.json"):
    json.load(open(p)); n += 1          # a broken file stops the upload
beaches = len(json.load(open(out + "/v1/index.json"))["beaches"])
files = len(glob.glob(out + "/v1/*.json"))
assert beaches > 400 and files >= beaches, f"only {files} files for {beaches} beaches"
json.load(open(out + "/v1/countries.json"))["off"]; json.load(open(out + "/flood/surge.json"))
print(n, "files,", beaches, "beaches")
PY
