#!/usr/bin/env node
// Writes the iPhone app's Coach Finder and Kit Store lists from the web app's own files, so both always show the same:
//   ios/App/Coaches.json = app.js SEA_SENSE (placed at their beach) + coaches/coaches.json, without any line marked off
//   ios/App/Brands.json  = kit/brands.json, without hidden or off brands
// Run again whenever a coach or brand changes:  node ios/tools/export_listings.js
const fs = require("fs"), path = require("path"), root = path.join(__dirname, "..", "..");
const app = fs.readFileSync(path.join(root, "app.js"), "utf8");
const start = app.indexOf("const SEA_SENSE = ["), end = app.indexOf("].filter(c => !c.off)", start);
if (start < 0 || end < 0) throw new Error("SEA_SENSE not found in app.js");
const seaSense = Function(`return ${app.slice(start + "const SEA_SENSE = ".length, end + 1)}`)();
const beaches = JSON.parse(fs.readFileSync(path.join(root, "ios", "App", "Beaches.json"), "utf8"));
const at = Object.fromEntries(beaches.map(b => [b.key, b]));
const keep = ["id", "name", "org", "acts", "town", "lat", "lon", "url", "photo", "hero", "pics", "bio", "addr", "said", "map", "country"];
const pick = c => Object.fromEntries(keep.filter(k => c[k] != null).map(k => [k, c[k]]));
const ss = seaSense.filter(c => !c.off).map(c => ({ ...c, lat: c.lat ?? at[c.B]?.lat, lon: c.lon ?? at[c.B]?.lon, seaSense: true }))
  .filter(c => c.lat != null).map(c => ({ ...pick(c), seaSense: true }));
const more = JSON.parse(fs.readFileSync(path.join(root, "coaches", "coaches.json"), "utf8")).filter(c => !c.off && c.lat != null).map(pick);
// said: the web keeps [quote, name] pairs; the app reads them as objects.
const coaches = [...ss, ...more].map(c => ({ ...c, said: c.said?.map(([text, name]) => ({ text, name: name || null })) }));
const brands = JSON.parse(fs.readFileSync(path.join(root, "kit", "brands.json"), "utf8")).filter(b => !b.hidden && !b.off);
fs.writeFileSync(path.join(root, "ios", "App", "Coaches.json"), JSON.stringify(coaches));
fs.writeFileSync(path.join(root, "ios", "App", "Brands.json"), JSON.stringify(brands));
console.log(`${coaches.length} coaches (${ss.length} Sea Sense), ${brands.length} brands`);
