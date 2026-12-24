"""Scottish Water's live storm overflow reports, cut down for phones.

    python water/scotland.py out.json

Their API is open for reuse (credit Scottish Water) but a web page can't read it (no CORS header) and it's about 3MB, so
.github/workflows/water.yml runs this every hour and saves the small copy on the "water-live" branch, where the app reads it.
"""
import json
import sys
import time
import urllib.request
from datetime import datetime

API = "https://api.scottishwater.co.uk/overflow-event-monitoring/v1/near-real-time"
STATUS = {"13": 1, "14": 0, "15": 0, "16": -1}   # overflowing, recent, none, no data -> releasing, not releasing, offline


def ms(text):
    return int(datetime.fromisoformat(text.replace("Z", "+00:00")).timestamp() * 1000) if text else None


def main(out):
    with urllib.request.urlopen(API, timeout=60) as r:
        data = json.load(r)
    rows = next(v for v in data.values() if isinstance(v, list))
    unknown = {x["OVERFLOW_STATUS_ID"] for x in rows} - set(STATUS)
    if len(rows) < 1000 or unknown:
        sys.exit(f"Unexpected reply: {len(rows)} overflows, unknown status {unknown}")   # keep the last copy; the app drops it after 6 hours
    keep = [[round(float(x["DISCHARGE_OVERFLOW_LOCATION_LATITUDE"]), 4), round(float(x["DISCHARGE_OVERFLOW_LOCATION_LONGITUDE"]), 4),
             STATUS[x["OVERFLOW_STATUS_ID"]], ms(x["OVERFLOW_START_DATETIME"]), ms(x["OVERFLOW_END_DATETIME"]), ms(x["LAST_TRANSMITTED_DATETIME"])]
            for x in rows if x["DISCHARGE_OVERFLOW_LOCATION_LATITUDE"]]
    newest = max(k[5] for k in keep if k[5] and k[5] <= time.time() * 1000)
    with open(out, "w") as f:
        json.dump({"source": "Scottish Water, " + API, "updated": newest, "overflows": keep}, f, separators=(",", ":"))
    print(len(keep), "overflows;", sum(k[2] == 1 for k in keep), "releasing; newest report", newest)


if __name__ == "__main__":
    main(sys.argv[1])
