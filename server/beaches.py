"""Beaches the data server builds a forecast for.

Mirrors the BEACHES table in the web app (app.js). Only the fields the server needs are here:
where the beach is, the Met Office / Copernicus model cell for the sea just off it, and the
offset that turns model sea level into height above chart datum.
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
    },
    "llanca": {
        "name": "Llançà", "area": "Grifeu beach, Catalonia, Spain", "county": "Girona", "country": "ES", "zone": "Europe/Madrid", "lat": 42.3812, "lon": 3.1557, "faces": 110,
        "streams": False, "left": None, "right": None, "cd": None,
        "weather_models": "best_match,gfs_seamless", "vis_model": "gfs_seamless",
        "cell": "TILEROW=1514&TILECOL=2084&I=104&J=250",
        "phy": MED_PHY, "level": "ssh_anfc_4.2km_PT15M-i_202611/zos",
        "level15": "ssh_anfc_4.2km_PT15M-i_202611/zos", "current": None,
        "wav": MED_WAV,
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
    },
}
