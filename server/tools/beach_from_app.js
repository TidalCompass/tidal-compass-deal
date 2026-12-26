#!/usr/bin/env node
// Prints server/beaches.py entries for beaches in the web app's BEACHES table, ready to paste in (Met Office NW Shelf beaches).
// Usage, from the repo root:  node server/tools/beach_from_app.js [path/to/app.js] st-margarets-bay sandwich-bay
const fs = require("fs");
const args = process.argv.slice(2), file = args[0]?.endsWith(".js") ? args.shift() : "app.js";
const src = fs.readFileSync(file, "utf8"), s = src.indexOf("const BEACHES = {"), e = src.indexOf("\n};", s);
const B = new Function(src.slice(s, e + 3).replace("const BEACHES =", "return") )();
const py = v => v === null || v === undefined ? "None" : v === true ? "True" : v === false ? "False" : Array.isArray(v) ? `[${v.map(py).join(", ")}]` : typeof v === "string" ? JSON.stringify(v) : String(v);
const NWS_PHY = "NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-", NWS_WAV = "NWSHELF_ANALYSISFORECAST_WAV_004_014/cmems_mod_nws_wav_anfc_1.5km_PT1H-i_202511/";
for (const k of args) { const b = B[k]; if (!b) throw Error("no beach " + k);
  if (b.phy !== NWS_PHY || b.wav !== NWS_WAV) throw Error(k + ": not a Met Office NW Shelf beach, write it by hand");
  const [, county, country] = b.label.split(", ");
  process.stdout.write(`    ${JSON.stringify(k)}: {
        "name": ${py(b.name)}, "area": ${py(b.area)}, "county": ${py(county)}, "country": ${py(country)}, "zone": ${py(b.zone)}, "lat": ${b.lat}, "lon": ${b.lon}, "faces": ${b.faces},
        "streams": ${py(b.streams)}, "left": ${py(b.left)}, "right": ${py(b.right)}, "cd": ${py(b.cd)},
        "full_ms": ${py(b.vmax)}, "rule": ${b.streams && b.clock ? '"clock"' : "None"}, "clock": ${py(b.clock ?? null)}, "cur_sign": ${py(b.curSign ?? 1)},
        "tide_fix": ${py(b.tide ?? null)},
        "weather_models": ${py(b.models)}, "vis_model": ${py(b.visModel ?? null)},
        "cell": ${py(b.cell)},
        "phy": NWS_PHY, "level": ${py(b.lvl)},
        "level15": ${py(b.lvl15)}, "current": ${py(b.cur)},
        "wav": NWS_WAV,
        ${b.streams ? `"slack_note": ${py(b.slackNote)}` : `"no_streams": ${py(b.noStreams)}`},
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": ${py(!!b.bigTide)}, "rip": ${py(!!b.rip)}, "acts": ${py(b.acts ?? null)},
        "acts_note": ${py(b.actsNote ?? null)},
        "not_surf": ${py(b.notSurf ?? null)},
    },
`); }
