"""Beaches the data server builds a forecast for.

Mirrors the BEACHES table in the web app (app.js). Only the fields the server needs are here:
where the beach is, the Met Office / Copernicus model cell for the sea just off it, and the
offset that turns model sea level into height above chart datum.

The 11 Sea Sense coaches' beaches (brighton ... margate) were copied from app.js BEACHES (web v=184);
St Margaret's Bay and Sandwich Bay (web v=210) with `node server/tools/beach_from_app.js <key>`.
cur_sign (app.js curSign, default 1) multiplies the model current (uo east or vo north) so that + means
flowing to your LEFT as you look out to sea. slack_note / no_streams are the web app's accuracy texts.
"""

NWS_PHY = "NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-"
NWS_WAV = "NWSHELF_ANALYSISFORECAST_WAV_004_014/cmems_mod_nws_wav_anfc_1.5km_PT1H-i_202511/"
MED_PHY = "MEDSEA_ANALYSISFORECAST_PHY_006_013/cmems_mod_med_phy-"
GLO_WAV = "GLOBAL_ANALYSISFORECAST_WAV_001_027/cmems_mod_glo_wav_anfc_0.083deg_PT3H-i_202411/"
MED_WAV = "MEDSEA_ANALYSISFORECAST_WAV_006_017/cmems_mod_med_wav_anfc_4.2km_PT1H-i_202311/"

BEACHES = {
    "deal": {
        "name": "Deal", "area": "Kent", "county": "Kent", "country": "UK", "zone": "Europe/London", "lat": 51.22, "lon": 1.42, "faces": 90,
        "streams": True, "left": "north", "right": "south", "cd": 3.85,
        "full_ms": 0.9, "rule": "deal",  # William's Deal rule: north HW-2h to HW+4h, else south (HW+4h since 23 Dec 2026)
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1367&TILECOL=2064&I=69&J=67",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
        "wav": NWS_WAV,
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf; web v=199).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": 'Deal is not a recognised surf beach. The nearest official surf beach is Joss Bay, Broadstairs, about 17km north, lifeguarded in summer.',
    },
    "st-margarets-bay": {
        "name": "St Margaret's Bay", "area": "Kent", "county": "Kent", "country": "UK", "zone": "Europe/London", "lat": 51.1511, "lon": 1.3861, "faces": 125,
        "streams": True, "left": "north-east", "right": "south-west", "cd": 4.13,
        "full_ms": 1.5, "rule": "clock", "clock": [-1.92, 4], "cur_sign": 1,
        "tide_fix": [2, 0.916],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1368&TILECOL=2063&I=220&J=142",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at St Margaret's Bay is worked out from high water (HW): about HW-1h55, when the stream turns north-east, and HW+4h, when it turns south-west. That's the average of the forecast models and published guides that agree to within about 30 minutes. It hasn't been checked with local people yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "St Margaret's Bay is not a recognised surf beach. The nearest official surf beach is Joss Bay, Broadstairs, about 25km north.",
    },
    "brighton": {
        "name": "Brighton", "area": "East Sussex", "county": "East Sussex", "country": "UK", "zone": "Europe/London", "lat": 50.8189, "lon": -0.1413, "faces": 192,
        "streams": True, "left": "east", "right": "west", "cd": 3.95,
        "full_ms": 0.36, "rule": "clock", "clock": [4.69, 11.12], "cur_sign": 1,
        "tide_fix": [1, 0.957],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1374&TILECOL=2046&I=70&J=169",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Brighton is worked out from high water (HW): about HW+4h40, when the stream turns east, and HW-1h20, when it turns west. That's the average of the forecast models and published guides that agree to within about 30 minutes. It hasn't been checked with local people yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "Brighton is not a recognised surf beach.",
    },
    "calshot": {
        "name": "Calshot", "area": "Hampshire", "county": "Hampshire", "country": "UK", "zone": "Europe/London", "lat": 50.81433, "lon": -1.30906, "faces": 127,
        "streams": False, "left": "east", "right": "west", "cd": 3.26,
        "full_ms": 0.38, "rule": None, "clock": None, "cur_sign": 1,
        "tide_fix": [-3, 0.951, -48],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1374&TILECOL=2033&I=43&J=165",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        "no_streams": "not shown. There is a stream here, but only one source gives its times, so they aren't confirmed yet. The Solent has a long stand at high water, sometimes with two highs, so high water times here can look uneven.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "Calshot is not a recognised surf beach.",
    },
    "portland": {
        "name": "Portland Bill", "area": "Dorset", "county": "Dorset", "country": "UK", "zone": "Europe/London", "lat": 50.5132, "lon": -2.4566, "faces": 180,
        "streams": True, "left": "east", "right": "west", "cd": 1.5,
        "full_ms": 2.5, "rule": None,
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1380&TILECOL=2020&I=17&J=75",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf; web v=199).
        "big_tide": True, "rip": False, "acts": ['dive'],
        "acts_note": "Portland Bill is a high-risk spot, used by experienced divers. It isn't a recognised swimming, paddleboarding, kayaking, dinghy sailing or surfing location.",
        "not_surf": 'Portland Bill is not a recognised surf beach.',
    },
    "wembury": {
        "name": "Wembury", "area": "Devon", "county": "Devon", "country": "UK", "zone": "Europe/London", "lat": 50.3177, "lon": -4.085, "faces": 182,
        "streams": True, "left": "east", "right": "west", "cd": 3.89,
        "full_ms": 0.39, "rule": "clock", "clock": [-2.15, 3.87], "cur_sign": 1,
        "tide_fix": [13, 1.015],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1383&TILECOL=2001&I=116&J=158",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Wembury is worked out from high water (HW): about HW-2h10, when the stream turns east, and HW+3h50, when it turns west. That's the average of the forecast models that agree to within about 30 minutes. It hasn't been checked against a published guide or local knowledge yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "Wembury gets surf at times, but surf reports aren't in the beta yet.",
    },
    "ilfracombe": {
        "name": "Ilfracombe", "area": "Devon", "county": "Devon", "country": "UK", "zone": "Europe/London", "lat": 51.2109, "lon": -4.1217, "faces": 353,
        "streams": True, "left": "west", "right": "east", "cd": 5.42,
        "full_ms": 0.94, "rule": "clock", "clock": [0.28, 6.26], "cur_sign": -1,
        "tide_fix": [8, 1.034],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1367&TILECOL=2001&I=28&J=84",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Ilfracombe is worked out from high water (HW): about HW+0h15, when the stream turns west, and HW-6h10, when it turns east. That's the average of the forecast models that agree to within about 30 minutes. It hasn't been checked against a published guide or local knowledge yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "Wildersmouth Beach is not a recognised surf beach.",
    },
    "manorbier": {
        "name": "Manorbier", "area": "Pembrokeshire", "county": "Pembrokeshire", "country": "UK", "zone": "Europe/London", "lat": 51.6426, "lon": -4.8054, "faces": 245,
        "streams": False, "left": "east", "right": "west", "cd": 4.95,
        "full_ms": 0.82, "rule": None, "clock": None, "cur_sign": 1,
        "tide_fix": [7, 1.032],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1359&TILECOL=1993&I=46&J=175",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        "no_streams": "not shown. There is a stream here, but the forecast model doesn't describe it well enough close to this beach, so its times aren't confirmed yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": True, "acts": None,
        "acts_note": None,
        "not_surf": "Manorbier is a known surf beach, but surf reports aren't in the beta yet.",
    },
    "lytham-st-annes": {
        "name": "Lytham St Annes", "area": "Lancashire", "county": "Lancashire", "country": "UK", "zone": "Europe/London", "lat": 53.752, "lon": -3.04, "faces": 230,
        "streams": True, "left": "south", "right": "north", "cd": 5.57,
        "full_ms": 0.4, "rule": "clock", "clock": [0.8, 7.9], "cur_sign": -1,
        "tide_fix": [6, 0.954],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1319&TILECOL=2013&I=61&J=239",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Lytham St Annes is worked out from high water (HW): about HW+0h50, when the stream turns south, and HW-4h30, when it turns north. That's the average of the forecast models that agree to within about 30 minutes. It hasn't been checked against a published guide or local knowledge yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "St Annes is not a recognised surf beach.",
    },
    "dunnet-bay": {
        "name": "Dunnet Bay", "area": "Caithness", "county": "Caithness", "country": "UK", "zone": "Europe/London", "lat": 58.6048, "lon": -3.3568, "faces": 284,
        "streams": False, "left": None, "right": None, "cd": 2.77,
        "full_ms": None, "rule": None, "clock": None, "cur_sign": 1,
        "tide_fix": [23, 0.894],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1220&TILECOL=2009&I=186&J=129",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": None,
        "wav": NWS_WAV,
        "no_streams": "not shown. The Met Office model shows almost no stream in the bay, and the published stream times we found disagree by nearly 2 hours, so we show none rather than guess. Much stronger streams run off Dunnet Head and in the Pentland Firth.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": True, "acts": None,
        "acts_note": None,
        "not_surf": "Dunnet Bay is a well-known surf beach, but surf reports aren't in the beta yet.",
    },
    "lerwick": {
        "name": "Lerwick", "area": "Shetland", "county": "Shetland", "country": "UK", "zone": "Europe/London", "lat": 60.14096, "lon": -1.1676, "faces": 165,
        "streams": False, "left": None, "right": None, "cd": 1.78,
        "full_ms": None, "rule": None, "clock": None, "cur_sign": 1,
        "tide_fix": [12, 0.923],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1186&TILECOL=2034&I=189&J=92",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": None,
        "wav": NWS_WAV,
        "no_streams": "not shown. The Met Office model shows almost no tidal stream at the Sands of Sound, so there's nothing reliable to show. Stronger streams can run further out, around the headlands.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "The Sands of Sound is not a recognised surf beach.",
    },
    "bamburgh": {
        "name": "Bamburgh", "area": "Northumberland", "county": "Northumberland", "country": "UK", "zone": "Europe/London", "lat": 55.6104, "lon": -1.7068, "faces": 22,
        "streams": True, "left": "north", "right": "south", "cd": 3.29,
        "full_ms": 0.47, "rule": "clock", "clock": [2.12, 8.32], "cur_sign": 1,
        "tide_fix": [25, 0.962],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1283&TILECOL=2028&I=177&J=102",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Bamburgh is worked out from high water (HW): about HW+2h05, when the stream turns north, and HW-4h05, when it turns south. Both times come from forecast models, and a published guide or study agrees to within about an hour. They haven't been checked with local people yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": True, "acts": None,
        "acts_note": None,
        "not_surf": "Bamburgh gets surf when the swell is right, but surf reports aren't in the beta yet.",
    },
    "south-shields": {
        "name": "South Shields", "area": "Tyne and Wear", "county": "Tyne and Wear", "country": "UK", "zone": "Europe/London", "lat": 54.9987, "lon": -1.4106, "faces": 62,
        "streams": True, "left": "north", "right": "south", "cd": 3.36,
        "full_ms": 0.52, "rule": "clock", "clock": [2.15, 8.4], "cur_sign": 1,
        "tide_fix": [25, 0.966],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1295&TILECOL=2032&I=35&J=142",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at South Shields is worked out from high water (HW): about HW+2h10, when the stream turns north, and HW-4h, when it turns south. That's the average of the forecast models that agree to within about 30 minutes. It hasn't been checked against a published guide or local knowledge yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": True, "acts": None,
        "acts_note": None,
        "not_surf": "South Shields is a well-known surf spot, but surf reports aren't in the beta yet.",
    },
    "margate": {
        "name": "Margate", "area": "Kent", "county": "Kent", "country": "UK", "zone": "Europe/London", "lat": 51.3926, "lon": 1.3979, "faces": 3,
        "streams": True, "left": "west", "right": "east", "cd": 3.22,
        "full_ms": 1.3, "rule": "clock", "clock": [-4.82, 0.83], "cur_sign": -1,
        "tide_fix": [8, 0.96],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1363&TILECOL=2063&I=220&J=227",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Margate is worked out from high water (HW): about HW-4h50, when the stream turns west, and HW+50 min, when it turns east. Both times are the average of the Met Office and European forecast models, which agree to within an hour. We found no published times for this spot. They haven't been checked with local people yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "Walpole Bay is not a recognised surf beach. The nearest official surf beach is Joss Bay, Broadstairs, about 5km east.",
    },
    "sandwich-bay": {
        "name": "Sandwich Bay", "area": "Kent", "county": "Kent", "country": "UK", "zone": "Europe/London", "lat": 51.2662, "lon": 1.3902, "faces": 72,
        "streams": True, "left": "north", "right": "south", "cd": 3.69,
        "full_ms": 0.56, "rule": "clock", "clock": [-2.14, 3.98], "cur_sign": 1,
        "tide_fix": [4, 0.931],
        "weather_models": "ukmo_seamless,best_match", "vis_model": None,
        "cell": "TILEROW=1366&TILECOL=2063&I=220&J=89",
        "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
        "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", "current": "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
        "wav": NWS_WAV,
        "slack_note": "Slack water at Sandwich Bay is worked out from high water (HW): about HW-2h10, when the stream turns north, and HW+4h, when it turns south. That's the average of the forecast models and published guides that agree to within about 30 minutes. It hasn't been checked with local people yet.",
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf).
        "big_tide": True, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": "Sandwich Bay is not a recognised surf beach. The nearest official surf beach is Joss Bay, Broadstairs, about 12km north.",
    },
    "llanca": {
        "name": "Llançà", "area": "Grifeu beach, Catalonia, Spain", "county": "Girona", "country": "ES", "zone": "Europe/Madrid", "lat": 42.3812, "lon": 3.1557, "faces": 110,
        "streams": False, "left": None, "right": None, "cd": None,
        "weather_models": "best_match,gfs_seamless", "vis_model": "gfs_seamless",
        "cell": "TILEROW=1514&TILECOL=2084&I=104&J=250",
        "phy": MED_PHY, "level": "ssh_anfc_4.2km_PT15M-i_202611/zos",
        "level15": "ssh_anfc_4.2km_PT15M-i_202611/zos", "current": None,
        "wav": MED_WAV,
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf; web v=199).
        "big_tide": False, "rip": False, "acts": None,
        "acts_note": None,
        "not_surf": 'Grifeu is not a recognised surf beach.',
    },
    # By Johnnie Mercer's Pier, looking out ESE over the Atlantic (web app v=178). Tide from NOAA CO-OPS predictions for station
    # 8658163, heights above MLLW (the US chart datum); Copernicus GLOBAL zos has no tide in it. No tidal streams. Waves every 3h.
    "wrightsville": {
        "name": "Wrightsville Beach", "area": "North Carolina, USA", "county": "North Carolina", "country": "USA",
        "zone": "America/New_York", "lat": 34.2128, "lon": -77.7893, "faces": 121,   # on the sand ~100m S of the pier (web v=180)
        "streams": False, "left": None, "right": None, "cd": 0, "noaa": "8658163",
        "weather_models": "best_match,gfs_seamless", "vis_model": None,
        "cell": "TILEROW=1633&TILECOL=1163&I=38&J=156",
        "phy": None, "level": None, "level15": None, "current": None,
        "wav": GLO_WAV, "wave_step": 3,
        # Risk Awareness inputs (app.js bigTide, rip, acts, actsNote, notSurf; web v=199).
        "big_tide": True, "rip": True, "acts": None,
        "acts_note": None,
        "not_surf": "Wrightsville Beach is a well-known surf beach, but surf reports aren't in the beta yet.",
    },
}


# ---------- Beaches in their own files (web app, since 24 Dec 2026) ----------
# Each beach added after the first 17 is beaches/<key>.js in the repo root, `window.TC_ENTRY = {...}` (see beaches/README.md),
# on top of the web app's UK_BEACH defaults. Read here so the server always has every beach the web app has.
def _entries():
    import json
    import pathlib
    folder = pathlib.Path(__file__).resolve().parent.parent / "beaches"
    out = {}
    for f in sorted(folder.glob("*.js")) if folder.is_dir() else []:
        text = f.read_text(encoding="utf-8")
        if "window.TC_ENTRY" not in text:
            continue
        e = json.loads(text[text.index("{", text.index("window.TC_ENTRY")):text.rindex("}") + 1])
        streams = bool(e.get("streams"))
        if e.get("country") in ("US", "CA"):
            # North America (24 Dec 2026, PR 121): tides from NOAA (station `noaa`, heights above MLLW, the US chart datum) or,
            # in Canada, from TICON-4 tidal constants (`harm`, CC BY 4.0; never the CHS API, whose licence bans commercial use),
            # with `level` the average level above chart datum. Waves from the global model, every 3 hours. No streams.
            out[e["key"]] = {
                "name": e["name"], "area": e.get("area", ""), "county": e["label"].split(", ")[-2], "country": "USA" if e["country"] == "US" else "CA",
                "label": e["label"], "zone": e["zone"], "lat": e["lat"], "lon": e["lon"], "faces": e["faces"],
                "streams": False, "left": None, "right": None, "cd": 0, "noaa": e.get("noaa"), "harm": e.get("harm"),
                "mean_level": e.get("level") or 0, "station": e.get("station"),
                "weather_models": e.get("models", "best_match,gfs_seamless"), "vis_model": None,
                "cell": e["cell"], "phy": None, "level": None, "level15": None, "current": None, "wav": GLO_WAV, "wave_step": 3,
                "no_streams": e.get("noStreams"), "streams_unsure": bool(e.get("streamsUnsure")),
                "units": e.get("units"), "emergency": e.get("emergency"),
                "big_tide": e.get("bigTide", True), "rip": bool(e.get("rip")), "acts": e.get("acts"),
                "acts_note": e.get("actsNote"), "not_surf": e.get("notSurf"),
            }
            continue
        out[e["key"]] = {
            "name": e["name"], "area": e.get("area", ""), "county": e.get("area") or e["label"].split(", ")[0], "country": e["label"].split(", ")[-1], "label": e["label"],
            "zone": e.get("zone", "Europe/London"), "lat": e["lat"], "lon": e["lon"], "faces": e["faces"],
            "streams": streams, "left": e.get("left"), "right": e.get("right"), "cd": e.get("cd"),
            "full_ms": e.get("vmax", 0.9), "rule": "clock" if streams and e.get("clock") else None, "clock": e.get("clock"),
            "cur_sign": e.get("curSign", 1),
            # [minutes the real tide runs later than the model, how big it is against the model's] (web LATE, SIZE)
            "tide_fix": e.get("tide"),
            "weather_models": e.get("models", "ukmo_seamless,best_match"), "vis_model": e.get("visModel"),
            "cell": e["cell"], "phy": NWS_PHY, "level": "ssh_anfc_1.5km-2D_PT1H-i_202511/zos",
            "level15": "ssh_anfc_1.5km-2D_PT15M-i_202511/zos",
            "current": f"cur_anfc_1.5km-2D_PT1H-i_202511/{e.get('cur', 'uo')}" if streams else None,
            "wav": NWS_WAV,
            "slack_note": e.get("slackNote"), "no_streams": e.get("noStreams"), "streams_unsure": bool(e.get("streamsUnsure")), "units": e.get("units"), "emergency": e.get("emergency"),
            "big_tide": e.get("bigTide", True), "rip": bool(e.get("rip")), "acts": e.get("acts"),
            "acts_note": e.get("actsNote"), "not_surf": e.get("notSurf"),
        }
    return out


for _k, _v in _entries().items():
    BEACHES.setdefault(_k, _v)
