// Every interpretation (sea state, pop-ups, Planning Assistant, hazard strips) follows the Tidal Compass analysis rulebook:
// https://claude.ai/artifact/9vvUapbCqVqFcqgeD36rx8 . Rule IDs (W2, S2, X1...) are defined there; if code and rulebook disagree, the rulebook wins.
// Tidal Compass · 3D Beach Forecast · Deal beta (web).
// A port of William's "3D Sea Forecast" widget for Deal: the sea seen from the beach, with the tidal stream,
// wind, swell and tide drawn together. Each element keeps one colour: wind yellow, stream light blue, swell navy, tide white.
{
// ---------- Beaches ----------
// Each beach: where it is, the way it faces (the compass bearing you look along out to sea), its time zone and its model cells.
// Llançà (Grifeu) has no tidal streams worth showing: the Mediterranean tide there is only about 20cm, so no stream arrows or strip.
const BEACHES = {
  deal: { key: "deal", name: "Deal", place: "Deal", area: "Kent", label: "Deal, Kent, UK", zone: "Europe/London", lat: 51.22, lon: 1.42, faces: 90, streams: true, rule: true, vmax: 0.9, left: "north", right: "south", bigTide: true, cd: 3.85,
    model: "Met Office", models: "ukmo_seamless,best_match", cache: "tc-deal-v7", cell: "TILEROW=1367&TILECOL=2064&I=69&J=67",
    phy: "NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-", lvl: "ssh_anfc_1.5km-2D_PT1H-i_202511/zos", lvl15: "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", cur: "cur_anfc_1.5km-2D_PT1H-i_202511/vo",
    wav: "NWSHELF_ANALYSISFORECAST_WAV_004_014/cmems_mod_nws_wav_anfc_1.5km_PT1H-i_202511/",
    // Shore facts (rulebook "Per-beach settings"): only claims that are true of that beach (William, 21 Dec 2026).
    shore: "a steep shingle beach", shoreK: 1.15, shoreWarn: ", dumping on the steep shingle",
    notSurf: "Deal is not a recognised surf beach. The nearest official surf beach is Joss Bay, Broadstairs, about 17km north, lifeguarded in summer.",
    map: {"w":5600,"up":0.66,"d":"M3000 100L2875 94L2647 101L2391 101L1936 82L1702 100L1579 105L1519 103L1296 112L989 105L410 19L155 11L0 0L-326 8L-746 -17L-897 -14L-1128 1L-1421 34L-1671 72L-2152 172L-2556 267L-2575 277L-2784 320L-2844 337L-3000 391L-3000 900L3000 900Z","b":"M-2897 389L-2749 341L-2296 249L-2019 180L-1900 155L-1880 125L-1777 104L-1529 64L-1310 34L-935 6L-795 2L-517 18L-247 26L-239 14L-211 10L-203 15L-200 24L-133 21L-13 26L325 61L558 99L568 93L590 92L595 66L614 68L613 92L638 95L638 116L898 142L899 127L904 128L903 135L908 136L908 143L1005 162L1013 119L1079 121L1076 170L1228 172L1258 168L1261 149L1278 155L1292 175L1492 173L1605 165L1723 162L1735 201L1944 201L2026 196L2173 194L2180 200L2197 199L2200 192L2335 191L2538 204L2545 159L2795 151L2940 163L3000 173L3000 104L1634 71L256 -43L-517 -42L-1406 -10L-2595 253L-3000 359L-3000 418ZM2197 206L2075 207L2075 251L2094 220L2129 223L2134 249L2159 243L2171 227L2198 228Z","pier":"M-219 11L-214 -266L-197 -265L-185 -253L-175 -263L-196 -285L-239 -286L-260 -265L-250 -254L-238 -266L-221 -266L-226 12Z","lm":[[-210,-270,"Deal Pier","pier"],[253,117,"Deal Castle","castle"],[2347,350,"Walmer Castle","castle"]]} },
  llanca: { key: "llanca", name: "Llançà", place: "Grifeu, Llançà", area: "Grifeu beach, Catalonia, Spain", label: "Llançà, Girona, ES", zone: "Europe/Madrid", lat: 42.3812, lon: 3.1557, faces: 110, streams: false, bigTide: false,
    model: "Copernicus", models: "best_match,gfs_seamless", cache: "tc-llanca-v3",
    // Visibility from NOAA GFS: best match here is Météo-France AROME, whose visibility dropped to 0.4-0.8km on clear mornings (20 Dec 2026, William: "completely wrong").
    visModel: "gfs_seamless", cell: "TILEROW=1514&TILECOL=2084&I=104&J=250",
    phy: "MEDSEA_ANALYSISFORECAST_PHY_006_013/cmems_mod_med_phy-", lvl: "ssh_anfc_4.2km_PT15M-i_202611/zos", lvl15: "ssh_anfc_4.2km_PT15M-i_202611/zos", cur: null,
    wav: "MEDSEA_ANALYSISFORECAST_WAV_006_017/cmems_mod_med_wav_anfc_4.2km_PT1H-i_202311/",
    // William (21 Dec 2026): Grifeu is NOT steep and the waves do NOT dump there, so no shore effect and no shore words.
    shore: null, shoreK: 1, shoreWarn: "",
    notSurf: "Grifeu is not a recognised surf beach.",
    map: {"w":3600,"up":0.8,"d":"M986 -1300L987 -1294L1001 -1294L1004 -1266L988 -1262L982 -1249L997 -1248L970 -1239L966 -1222L950 -1212L935 -1229L924 -1226L925 -1236L910 -1224L893 -1230L881 -1225L876 -1217L892 -1206L894 -1192L882 -1188L879 -1165L873 -1159L833 -1159L838 -1177L830 -1183L797 -1173L814 -1191L802 -1202L791 -1203L768 -1192L757 -1178L792 -1157L795 -1141L784 -1128L754 -1132L763 -1116L754 -1109L757 -1096L774 -1077L753 -1073L753 -1062L729 -1043L679 -1038L655 -1043L640 -1052L627 -1048L618 -1055L599 -1050L588 -1046L582 -1033L584 -1021L628 -1000L589 -1007L592 -990L540 -1002L477 -993L452 -979L440 -960L429 -915L451 -778L495 -779L510 -791L509 -804L476 -801L465 -918L492 -922L491 -940L542 -947L591 -906L581 -894L609 -870L617 -880L645 -856L746 -982L842 -899L734 -766L715 -751L696 -747L675 -755L572 -843L579 -852L573 -858L554 -846L556 -836L661 -741L700 -729L732 -746L829 -863L847 -839L861 -806L876 -747L883 -670L878 -643L858 -604L821 -562L759 -525L724 -522L700 -549L686 -548L664 -537L639 -504L627 -496L618 -498L615 -483L601 -470L605 -461L597 -466L590 -464L591 -459L619 -433L636 -452L660 -430L637 -405L605 -436L592 -441L589 -427L583 -441L575 -445L569 -438L573 -411L547 -397L536 -403L544 -416L547 -438L541 -438L538 -429L507 -426L514 -437L510 -455L492 -440L462 -436L449 -425L463 -396L437 -418L420 -407L417 -396L408 -399L406 -385L415 -377L413 -367L420 -359L412 -342L427 -333L420 -325L423 -314L448 -308L444 -285L415 -248L393 -253L382 -247L383 -262L373 -256L365 -260L325 -251L309 -234L302 -220L314 -221L315 -212L331 -206L335 -173L323 -141L297 -103L307 -81L301 -69L303 -52L294 -51L275 -67L285 -43L280 -39L255 -35L243 -41L235 -73L227 -70L223 -77L229 -90L224 -98L191 -54L184 -54L147 -3L126 -3L105 -15L85 -1L30 8L-10 -3L-38 -25L-54 -59L-47 -63L-45 -86L-30 -110L-43 -96L-52 -115L-69 -99L-71 -113L-75 -105L-87 -128L-96 -123L-88 -112L-111 -105L-112 -99L-131 -101L-140 -114L-162 -118L-169 -114L-158 -105L-161 -101L-182 -102L-237 -76L-248 -106L-252 -85L-263 -96L-291 -87L-305 -93L-342 -121L-356 -146L-390 -131L-421 -130L-450 -137L-465 -152L-474 -144L-527 -157L-557 -180L-602 -230L-624 -301L-603 -321L-575 -378L-560 -388L-564 -412L-634 -407L-656 -392L-661 -399L-684 -403L-716 -398L-722 -391L-706 -368L-686 -371L-680 -377L-677 -373L-689 -366L-687 -352L-696 -341L-711 -337L-714 -347L-723 -335L-729 -348L-722 -364L-740 -387L-754 -389L-741 -370L-781 -354L-770 -371L-778 -382L-799 -384L-804 -401L-831 -404L-834 -413L-848 -397L-857 -406L-904 -426L-901 -395L-906 -393L-942 -426L-949 -425L-955 -400L-967 -398L-978 -403L-987 -423L-1000 -421L-1010 -438L-1038 -438L-1046 -446L-1028 -478L-1051 -495L-1036 -498L-1058 -510L-1089 -512L-1088 -519L-1071 -524L-1074 -533L-1066 -540L-1085 -556L-1107 -563L-1107 -572L-1096 -576L-1099 -583L-1119 -578L-1125 -586L-1136 -573L-1163 -568L-1167 -549L-1199 -549L-1226 -530L-1203 -526L-1162 -541L-1195 -520L-1197 -491L-1233 -477L-1170 -485L-1173 -469L-1199 -455L-1203 -443L-1222 -428L-1203 -432L-1193 -421L-1177 -424L-1171 -419L-1209 -389L-1194 -384L-1195 -367L-1170 -343L-1189 -333L-1244 -325L-1241 -319L-1200 -314L-1239 -300L-1243 -265L-1258 -278L-1271 -277L-1290 -265L-1304 -276L-1283 -251L-1293 -240L-1285 -228L-1251 -217L-1283 -219L-1285 -211L-1293 -212L-1282 -199L-1289 -183L-1311 -188L-1312 -181L-1288 -172L-1274 -150L-1260 -144L-1242 -152L-1237 -185L-1214 -192L-1197 -189L-1150 -155L-1146 -139L-1156 -125L-1150 -123L-1150 -105L-1121 -97L-1117 -86L-1128 -81L-1125 -75L-1109 -68L-1075 -69L-1056 -56L-1055 -72L-1047 -66L-1024 -73L-1014 -63L-994 -82L-965 -82L-932 -54L-920 -25L-921 -7L-934 -5L-925 5L-932 9L-925 26L-947 29L-927 43L-929 65L-955 73L-952 82L-935 93L-930 126L-951 205L-957 214L-978 219L-968 247L-972 267L-989 269L-987 287L-999 298L-1020 302L-1029 297L-1001 322L-992 337L-969 349L-968 391L-975 410L-959 446L-965 465L-978 448L-986 448L-973 484L-973 500L2000 500L2000 -1300L1681 -1300L1665 -1269L1638 -1241L1604 -1236L1583 -1220L1547 -1206L1527 -1212L1533 -1223L1527 -1231L1514 -1223L1516 -1212L1511 -1205L1487 -1203L1459 -1203L1432 -1228L1427 -1244L1433 -1253L1420 -1254L1438 -1264L1428 -1281L1415 -1268L1422 -1288L1412 -1292L1419 -1300L1394 -1299L1403 -1272L1378 -1285L1384 -1267L1361 -1262L1341 -1266L1283 -1300ZM-1597 500L-1620 476L-1620 458L-1591 448L-1619 449L-1622 430L-1592 411L-1592 399L-1616 412L-1631 438L-1664 431L-1693 394L-1712 386L-1718 373L-1730 374L-1733 353L-1788 327L-1806 312L-1813 284L-1831 287L-1844 275L-1855 278L-1859 260L-1871 265L-1888 254L-1936 246L-1956 222L-1973 228L-1977 223L-2000 220L-2000 500ZM-1226 -570L-1207 -566L-1185 -575L-1181 -594L-1196 -580L-1207 -588L-1207 -579ZM955 -1270L962 -1249L974 -1247L958 -1277L941 -1285ZM593 -1071L632 -1058L641 -1071L625 -1078L613 -1073L610 -1086L595 -1080ZM-1197 -353L-1221 -351L-1209 -342L-1191 -343ZM-569 -431L-580 -448L-590 -446L-612 -418L-578 -423ZM-1300 -163L-1307 -158L-1303 -145L-1284 -139L-1282 -155ZM-359 -187L-367 -176L-359 -165L-349 -162L-340 -179L-323 -188L-300 -216L-317 -202L-309 -225L-321 -226L-345 -198L-344 -182ZM631 -506L657 -540L657 -544L653 -546L639 -534L629 -518ZM361 -287L337 -266L339 -261L359 -264L359 -274L372 -290Z","b":"M1017 -1269L1013 -1277L1005 -1277L1003 -1247L1010 -1250ZM992 -1226L972 -1233L966 -1222L950 -1212L951 -1208L966 -1197L981 -1200L992 -1211ZM1268 -1299L1304 -1270L1314 -1268L1321 -1277L1283 -1300ZM779 -1075L753 -1073L757 -1068L753 -1062L729 -1043L753 -1044L759 -1040L772 -1055L786 -1060ZM1384 -1272L1384 -1267L1375 -1262L1336 -1265L1339 -1258L1356 -1258L1373 -1249L1400 -1258L1401 -1264ZM-960 -398L-979 -404L-981 -397L-965 -380L-950 -386L-945 -394L-953 -404ZM1583 -1220L1547 -1206L1527 -1212L1516 -1212L1511 -1205L1459 -1203L1440 -1216L1429 -1234L1422 -1209L1431 -1195L1452 -1180L1472 -1186L1496 -1180L1514 -1201L1526 -1200L1530 -1193L1556 -1194L1579 -1206L1596 -1206L1609 -1222L1604 -1236ZM1687 -1297L1680 -1299L1671 -1282L1677 -1279L1676 -1270L1666 -1273L1653 -1253L1638 -1241L1624 -1237L1657 -1217L1672 -1229ZM-1240 -196L-1243 -186L-1240 -178L-1237 -185L-1227 -189L-1197 -189L-1159 -167L-1150 -155L-1126 -180L-1129 -184L-1155 -173L-1168 -174L-1183 -185L-1190 -204L-1198 -207ZM1847 -1294L1873 -1294L1894 -1282L1937 -1300L1844 -1300ZM-695 -342L-711 -337L-710 -332L-700 -332L-687 -338L-687 -352ZM907 -806L892 -846L851 -890L829 -863L847 -839L861 -806L876 -747L883 -670L878 -643L858 -604L821 -562L809 -555L797 -537L870 -525L883 -532L845 -548L850 -560L857 -563L890 -633L913 -735L914 -770ZM-557 -180L-602 -230L-613 -255L-624 -301L-635 -283L-607 -213L-564 -163L-538 -147L-504 -136L-480 -139L-474 -144L-527 -157ZM-908 -52L-940 -91L-952 -91L-965 -82L-944 -69L-932 -54L-920 -22L-903 -38ZM-315 -85L-305 -93L-342 -121L-350 -142L-356 -146L-362 -148L-367 -141L-390 -131L-421 -130L-450 -137L-451 -128L-402 -111L-373 -125L-351 -99ZM853 -511L784 -524L770 -531L742 -519ZM-933 148L-946 186L-932 183L-933 167L-926 153L-922 122L-928 96L-935 93L-930 126ZM-1631 438L-1655 432L-1657 438L-1641 449L-1619 449L-1622 430L-1627 427ZM443 -265L466 -286L467 -309L462 -312L448 -308L450 -302L435 -267L437 -263ZM-1597 500L-1616 485L-1621 467L-1627 470L-1627 484L-1619 500ZM331 -206L335 -173L328 -150L348 -168L350 -188L343 -207L333 -215L326 -213L322 -211ZM32 8L-10 -3L-38 -25L-54 -59L-63 -56L-69 -26L-60 -2L-32 17L15 37L55 47L65 42L71 25L71 3ZM277 -27L283 -41L254 -36L243 -41L237 -53L235 -41L242 -27L268 -22ZM119 3L141 10L152 2L147 -3L136 -1L117 -8Z","pier":"","lm":[[727,-900,"Port de Llançà","port"],[-349,-141,"Punta del Cros","point"]]} },
  // Portland Bill, Dorset: you stand at the tip of the Bill looking south over Portland Race. The stream runs east and west
  // across the end of the Bill (Met Office current uo, eastward), so here "left" (looking out) is east. No local rule: turns and
  // strength come from the model alone, at the race itself (50.497N 2.455W). Checked 19-21 Dec 2026 against published guidance
  // (turn times within about 30 min; model speeds well below the 7-10 knots pilots report at strong springs).
  portland: { key: "portland", name: "Portland Bill", place: "Portland Bill", area: "Dorset", label: "Portland Bill, Dorset, UK", zone: "Europe/London", lat: 50.5132, lon: -2.4566, faces: 180,
    streams: true, rule: false, vmax: 2.5, left: "east", right: "west", bigTide: true, cd: 1.5, race: "Portland Race",   // cd: checked v Admiralty EasyTide Portland 20 Dec 2026 (model mean ~0.5m low)
    // Activities (William, 19 Dec): only the ones this spot is used for, plus a factual note about the place (never "you shouldn't").
    acts: ["boat", "dive"], pose: "watch",   // William: a place for watching birds and boats, so a telescope on a tripod instead of stretching
    actsNote: "Portland Bill is a high-risk spot, used by boaters and experienced divers. It isn't a recognised swimming, paddleboarding, kayaking, dinghy sailing or surfing location.",
    model: "Met Office", models: "ukmo_seamless,best_match", cache: "tc-portland-v1", cell: "TILEROW=1380&TILECOL=2020&I=17&J=75",
    phy: "NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-", lvl: "ssh_anfc_1.5km-2D_PT1H-i_202511/zos", lvl15: "ssh_anfc_1.5km-2D_PT15M-i_202511/zos", cur: "cur_anfc_1.5km-2D_PT1H-i_202511/uo",
    wav: "NWSHELF_ANALYSISFORECAST_WAV_004_014/cmems_mod_nws_wav_anfc_1.5km_PT1H-i_202511/",
    shore: "rocky ledges", shoreK: 1.3, shoreWarn: " onto rocky ledges",
    notSurf: "Portland Bill is not a recognised surf beach.",
    map: {"w":8000,"up":0.66,"d":"M-386 343L-382 353L-383 342ZM-29 1298L52 1155L95 1123L127 1084L123 1064L139 1034L192 968L197 908L221 824L216 799L241 759L250 713L235 703L241 690L252 694L257 669L261 368L225 327L221 366L215 364L217 296L204 289L214 272L211 120L189 110L183 90L165 92L162 80L108 46L93 16L40 -7L21 -25L5 -20L-5 4L-17 -13L-24 24L-41 25L-63 44L-58 59L-89 103L-91 120L-144 173L-138 191L-157 194L-178 176L-206 205L-199 246L-236 217L-272 238L-271 268L-286 299L-273 334L-281 343L-297 329L-293 363L-319 376L-325 397L-333 383L-400 374L-403 344L-415 346L-417 404L-439 409L-461 435L-471 425L-475 450L-480 453L-487 418L-528 431L-526 460L-547 490L-535 511L-562 536L-573 519L-587 530L-590 563L-580 576L-613 603L-635 592L-648 660L-679 668L-694 631L-708 640L-694 662L-706 663L-722 639L-727 658L-750 638L-754 673L-777 721L-818 729L-835 716L-841 730L-863 739L-872 728L-883 753L-906 759L-957 816L-965 811L-992 853L-973 897L-976 951L-986 953L-996 1002L-1059 1090L-1055 1136L-1079 1149L-1121 1197L-1124 1214L-1234 1320L-32 1320Z","b":"M150 221L151 257L169 268L163 278L174 284L164 303L176 313L178 343L204 363L192 330L202 281L192 234L196 204L170 178L146 199L178 213Z","pier":"","lm":[[-2,121,"Portland Bill Lighthouse","building","l"],[209,118,"Pulpit Rock","point","r"],[-383,716,"Old Lower Lighthouse","building","r"]],"race":[-101,-1788]} },
  // Wrightsville Beach, North Carolina (William, 23 Dec 2026): our first beach outside Europe. You stand on the beach about
  // 100m south of Johnnie Mercer's Pier (facing 121°, from the Overture coastline) looking out ESE over the Atlantic. Tide: NOAA tide predictions for station 8658163 (Wrightsville Beach,
  // at the pier), heights above Mean Lower Low Water, the US chart datum; Open-Meteo sea level if NOAA can't be reached.
  // No tidal streams: there's no reliable stream forecast along this open beach (the strong tidal currents are in Masonboro
  // and Mason Inlets at each end of the island), so none is shown rather than estimated. Rip currents are this beach's main hazard.
  wrightsville: { key: "wrightsville", name: "Wrightsville Beach", place: "Wrightsville Beach", area: "North Carolina, USA", label: "Wrightsville Beach, North Carolina, USA", zone: "America/New_York", lat: 34.2128, lon: -77.7893, faces: 121,
    streams: false, bigTide: true, cd: 0, noaa: "8658163", rip: true,
    model: "Copernicus", models: "best_match,gfs_seamless", cache: "tc-wrightsville-v1", cell: "TILEROW=1633&TILECOL=1163&I=38&J=156",
    phy: null, lvl: null, lvl15: null, cur: null,
    wav: "GLOBAL_ANALYSISFORECAST_WAV_001_027/cmems_mod_glo_wav_anfc_0.083deg_PT3H-i_202411/", wavStep: 3,
    shore: null, shoreK: 1, shoreWarn: "",
    notSurf: "Wrightsville Beach is a well-known surf beach, but surf reports aren't in the beta yet.",
    // Map (William, 23 Dec: every 3D forecast must have its map): Overture Maps release 2026-12-16 (land, beaches, pier; from OpenStreetMap, ODbL).
    map: {"w":3000,"up":0.66,"d":"M1786 842L1752 900L1800 900L1800 826ZM1618 841L1672 751L1680 728L1674 716L1667 712L1590 715L1484 736L1454 725L1447 708L1425 713L1416 724L1410 747L1408 788L1411 829L1409 900L1593 900ZM1200 885L1213 876L1203 854L1201 773L1203 718L1182 647L1174 637L1163 630L1127 621L1086 628L1014 633L981 629L964 623L962 628L908 612L823 576L825 557L756 550L738 549L718 560L617 580L571 585L523 579L462 586L446 584L393 601L394 608L355 620L348 619L315 639L186 684L154 681L135 682L118 676L99 678L42 676L8 685L-13 686L-72 708L-89 710L-118 706L-130 708L-132 693L-152 692L-155 695L-155 716L-194 727L-210 739L-246 781L-253 800L-242 826L-214 851L-186 859L-151 861L-141 857L-135 864L-129 889L-133 892L-153 891L-171 894L-186 891L-194 886L-204 891L-200 900L1200 900ZM1504 67L1333 52L1101 38L987 26L806 15L407 8L171 -4L-80 -12L-281 -11L-1110 27L-1533 66L-1800 70L-1800 436L-1692 427L-1620 433L-1591 426L-1559 400L-1532 398L-1503 408L-1484 408L-1460 395L-1374 370L-1340 366L-1280 350L-1243 337L-1148 321L-1117 324L-1089 315L-1064 313L-997 316L-893 309L-854 320L-817 344L-807 357L-801 385L-804 398L-808 403L-850 434L-884 468L-912 484L-928 487L-1000 552L-1055 591L-1059 614L-1105 658L-1105 666L-1162 724L-1179 749L-1201 766L-1206 775L-1212 769L-1225 771L-1291 834L-1310 873L-1316 900L-756 900L-723 881L-676 864L-578 847L-545 827L-526 786L-531 757L-537 745L-540 717L-549 691L-545 682L-539 682L-535 688L-515 775L-510 787L-506 790L-431 801L-409 790L-402 779L-395 745L-378 690L-361 649L-372 627L-371 596L-333 530L-298 477L-299 467L-310 457L-336 447L-364 448L-393 438L-417 439L-439 444L-451 451L-461 463L-487 512L-526 552L-544 587L-559 609L-583 617L-598 617L-621 611L-635 618L-647 630L-669 642L-680 639L-698 628L-719 620L-759 616L-831 593L-837 589L-835 586L-873 570L-892 567L-921 568L-877 524L-862 520L-802 549L-782 546L-704 581L-667 581L-647 558L-550 460L-486 420L-469 392L-540 343L-579 302L-577 287L-549 253L-525 254L-487 271L-356 349L-358 365L-315 396L-303 399L-290 380L-272 364L-227 369L-212 376L-201 391L-193 410L-191 446L-194 472L-198 476L-181 507L-30 504L-7 502L23 491L70 465L85 453L100 431L134 392L181 347L237 304L258 293L272 291L360 303L459 324L514 331L566 331L594 322L632 326L679 320L750 325L757 320L764 323L764 341L804 338L819 333L908 299L930 293L959 292L966 297L1033 290L1116 276L1203 287L1235 285L1258 291L1272 302L1354 297L1527 308L1603 304L1608 310L1642 311L1647 316L1687 316L1689 319L1721 321L1730 310L1800 311L1800 79ZM-532 899L-535 893L-552 884L-564 873L-570 871L-610 884L-641 900ZM-1371 900L-1374 871L-1360 838L-1358 823L-1360 818L-1377 820L-1421 846L-1427 846L-1438 834L-1414 830L-1404 823L-1411 810L-1391 798L-1360 771L-1342 740L-1328 703L-1322 658L-1327 622L-1326 606L-1307 550L-1303 518L-1307 467L-1312 436L-1316 427L-1330 427L-1350 440L-1373 439L-1403 448L-1441 444L-1455 446L-1499 467L-1549 471L-1564 482L-1578 484L-1594 482L-1633 455L-1652 451L-1707 458L-1728 458L-1761 451L-1800 452L-1800 900Z","b":"M1504 67L1333 52L1101 38L987 26L806 15L407 8L171 -4L-80 -12L-281 -11L-1110 27L-1533 66L-1800 70L-1800 119L-1657 115L-1615 97L-210 52L-98 46L338 68L735 70L1503 107L1800 115L1800 79Z","pier":"M-175 -188L-170 -188L-170 -207L-186 -208L-186 -188L-181 -187L-182 22L-188 28L-188 60L-166 61L-166 23L-176 13Z","lm":[[-186,-60,"Johnnie Mercer's Pier","pier","l"]]} },
};
// map: the coast around the beach for the map strip, in metres from where you stand (x to your right, y towards the land,
// so the sea is at the top), drawn from OpenStreetMap data (ODbL) via Overture Maps. d = land, b = beaches.
// Grifeu: Platja de Grifeu, north of Llançà harbour (OpenStreetMap); facing 110° (ESE) worked out from the coastline there.
// The beach shown: ?beach=llanca in the address, else the last one picked, else Deal.
// Each beach has its own address (William, 23 Dec 2026): tidalcompass.github.io/tidal-compass-<beach>, e.g. tidal-compass-wrightsville.
// Those pages live in the tidalcompass.github.io repository: each is a tiny page that loads this app with window.TC_BEACH set.
// Deal keeps /tidal-compass-deal/ (and always shows Deal there). Old ?beach= links are sent to that beach's own page.
const LIVE_SITE = location.hostname === "tidalcompass.github.io", PAGE = k => (k === "deal" ? "/tidal-compass-deal/" : `/tidal-compass-${k}/`);
const BEACH = (() => { const q = new URLSearchParams(location.search).get("beach"), fixed = BEACHES[window.TC_BEACH] ? window.TC_BEACH : null;
  let k = fixed ?? (q && BEACHES[q] ? q : null);
  // On the live site the address decides the beach (the Deal address shows Deal); elsewhere (tests) the last one picked.
  // Home Screen icons made before 23 Dec open the Deal address: there the last beach picked still wins, so they keep their beach.
  const homeIcon = matchMedia("(display-mode: standalone)").matches || navigator.standalone === true;
  try { if (k) localStorage.setItem("tc-beach", k); else if (!LIVE_SITE || homeIcon) k = localStorage.getItem("tc-beach"); } catch {}
  k = BEACHES[k] ? k : "deal";
  if (LIVE_SITE && !fixed && k !== "deal") { const u = new URLSearchParams(location.search); u.delete("beach"); location.replace(PAGE(k) + (u.toString() ? "?" + u : "")); }
  return BEACHES[k]; })();
const ZONE = BEACH.zone, LANG = "en-GB", HOUR = 3600000, DAY = 86400000, AHEAD = 24, SPAN = 5 * DAY;   // William (23 Dec): the forecast covers the next 5 days
const SPOT = { lat: BEACH.lat, lon: BEACH.lon };
// Emergency number by country: 999 and the Coastguard in the UK, 112 in Spain, 911 and the Coast Guard in the USA.
const SOS = BEACH.zone.startsWith("America/") ? "call <b>911</b> and ask for the <b>Coast Guard</b>" : BEACH.zone === "Europe/Madrid" ? "call <b>112</b>" : "call <b>999</b> and ask for the <b>Coastguard</b>";
// Bearings are drawn as if the beach faced east (as at Deal); ROT turns them for a beach facing another way.
const ROT = BEACH.faces - 90;
// Tidal streams run along the shore: st.north = flowing to your LEFT as you look out to sea (north at Deal, east at Portland).
// The model current is positive that way at both (Deal: northward vo; Portland: eastward uo). Full strength = BEACH.vmax m/s.
const LEFT = BEACH.left ?? "north", RIGHT = BEACH.right ?? "south", VMAX = BEACH.vmax ?? 0.9;
const sDir = left => (left ? LEFT : RIGHT), sAbbr = left => sDir(left)[0].toUpperCase(), sKmh = st => st.v * VMAX * 3.6;

// Open-Meteo: weather, wind, water temperature and 15 days of sea level for the tidal coefficient; waves only as a fallback.
// Weather comes from the Met Office models (UKV 2 km for the next 2 days, then Met Office global), via Open-Meteo;
// Open-Meteo's best match fills anything the Met Office models lack (UV beyond 2 days).
const OM_WHERE = `latitude=${SPOT.lat}&longitude=${SPOT.lon}&timeformat=unixtime&timezone=GMT&forecast_days=7`;
const MARINE = "https://marine-api.open-meteo.com/v1/marine?" + OM_WHERE + "&past_days=15&cell_selection=sea&hourly=sea_level_height_msl,swell_wave_height,swell_wave_period,wave_period,swell_wave_direction,wave_height,wave_direction,sea_surface_temperature";
const SKY = "https://api.open-meteo.com/v1/forecast?" + OM_WHERE + "&past_days=1&wind_speed_unit=kn&models=" + BEACH.models + "&hourly=temperature_2m,weather_code,is_day,wind_speed_10m,wind_gusts_10m,wind_direction_10m,uv_index,pressure_msl,visibility";
// Met Office 1.5 km North-West Shelf model (Copernicus Marine) for the sea just off Deal beach, 51.216 N 1.424 E:
// hourly sea level (zos, m) and northward current (vo, m/s), one value per request.
const MO = "https://wmts.marine.copernicus.eu/teroWmts?SERVICE=WMTS&VERSION=1.0.0&REQUEST=GetFeatureInfo&LAYER=" + BEACH.phy;
const MO_AT = "&STYLE=&TILEMATRIXSET=EPSG:3857&TILEMATRIX=12&" + BEACH.cell + "&INFOFORMAT=application/json&TIME=";
// Met Office 1.5 km wave model (same service, same spot): typical (significant) wave height VHM0, largest (maximum) wave height VCMX,
// peak period VTPK, direction waves come from VMDR, and the main swell's height VHM0_SW1.
const WAV = "https://wmts.marine.copernicus.eu/teroWmts?SERVICE=WMTS&VERSION=1.0.0&REQUEST=GetFeatureInfo&LAYER=" + BEACH.wav;   // Llançà: Mediterranean wave model 4.2 km, same variables
const WAVES = ["VHM0", "VCMX", "VTPK", "VMDR", "VHM0_SW1"];
// zos15 = the same sea level every 15 minutes, used to pin down the times of high and low water.
const moUrl = (v, t) => (WAVES.includes(v) ? WAV + v : MO + (v === "vo" ? BEACH.cur : v === "zos15" ? BEACH.lvl15 : BEACH.lvl))
  + MO_AT + new Date(t).toISOString().slice(0, 19) + "Z";

const C = { ink: "#20243F", sand: "#E9C686", stream: "#9FE4FF", swell: "#0C285A", tide: "#FFFFFF", wind: "#FFD700", accent: "#12459C" };
const num = v => (typeof v === "number" && isFinite(v) ? v : null);
// Old comparison links (?swell=A/B/C, ?v=) quietly go back to the plain address.
{ const q = new URLSearchParams(location.search); if (q.has("swell") || q.has("v")) { q.delete("swell"); q.delete("v"); history.replaceState(null, "", location.pathname + (q.toString() ? "?" + q : "") + location.hash); } }
const $ = id => document.getElementById(id);
const esc = s => String(s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

// ---------- Time and units (24-hour, metric) ----------
const fmt = (o) => new Intl.DateTimeFormat(LANG, { timeZone: ZONE, ...o });
const F_CLOCK = fmt({ hour: "2-digit", minute: "2-digit", hourCycle: "h23" });
const F_DAY = fmt({ weekday: "short", day: "numeric", month: "short" });
const F_YMD = fmt({ year: "numeric", month: "2-digit", day: "2-digit" });
const clock = ms => F_CLOCK.format(new Date(ms));
const dayKey = ms => F_YMD.format(new Date(ms));
const kmh = kn => Math.round(kn * 1.852);
// William (23 Dec): wind is SHOWN in knots (kn). Thresholds stay in km/h inside the code; kn(x) turns a km/h figure from kmh() back into
// whole knots for display (kmh(hr.k) -> kn() gives the same as Math.round(hr.k) to within the rounding).
const kn = kph => Math.round(kph / 1.852), KN = v => Math.round(v);
// Beaufort force from knots (William, 23 Dec: shown in brackets in the Wind pop-up with km/h).
const bft = k => { const i = [1, 4, 7, 11, 17, 22, 28, 34, 41, 48, 56, 64].findIndex(x => Math.round(k) < x); return i < 0 ? 12 : i; };
const metres = m => m.toFixed(1) + "m";
const signed = m => (m >= 0 ? "+" : "−") + Math.abs(m).toFixed(1) + "m";
const ROSE = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"];
const compass = d => (d == null ? "" : ROSE[Math.round(d / 22.5) % 16]);
const until = ms => { const m = Math.max(0, Math.round(ms / 60000)), h = Math.floor(m / 60); return h ? h + "h" + (m % 60 ? " " + (m % 60) + "m" : "") : m + "m"; };

// ---------- Data ----------
// Wave sizes are the largest waves you will meet: the Met Office's maximum wave height. Only when that model can't be reached,
// 1.8 x Open-Meteo's total wave height (swell and wind waves together) stands in for it.
const big = v => (v == null ? null : v * 1.8);

// Highs and lows from evenly spaced levels: the top of a parabola through the 3 points around each turn.
const turns = pts => pts.flatMap((p, i) => {
  if (i < 3 || i > pts.length - 4) return [];
  const near = pts.slice(i - 3, i + 4).map(q => q.h), k = p.h === Math.max(...near) ? 1 : p.h === Math.min(...near) ? -1 : 0;
  if (!k || pts[i - 1].h === p.h) return [];
  const a = pts[i - 1].h, c = pts[i + 1].h, bend = a - 2 * p.h + c, x = bend ? (a - c) / (2 * bend) : 0;
  return [{ t: Math.round(p.t + x * (pts[i + 1].t - p.t)), h: p.h - (a - c) * x / 4, k }];
});

const getJson = async url => { const r = await fetch(url); if (!r.ok) throw new Error("HTTP " + r.status); return r.json(); };
// Run many small requests, a few at a time.
const pool = async (items, n, fn) => { const out = new Array(items.length); let next = 0;
  await Promise.all(Array.from({ length: n }, async () => { while (next < items.length) { const i = next++; out[i] = await fn(items[i]); } })); return out; };
const moVals = (v, ts) => pool(ts, 10, t => fetch(moUrl(v, t)).then(r => (r.ok ? r.json() : null)).then(j => num(j?.features?.[0]?.properties?.value)).catch(() => null));
const moSeries = async (v, from, to, every = 1) => { const ts = []; for (let t = from; t <= to; t += every * HOUR) ts.push(t);
  const vals = await moVals(v, ts);
  return ts.map((t, k) => ({ t, h: vals[k] })).filter(p => p.h != null); };
// Met Office waves every few hours: { t, hs: typical height, x: largest, p: peak period, d: from (degrees), w: swell height }.
const moWaves = async (from, to, every) => { const ts = []; for (let t = from; t <= to; t += every * HOUR) ts.push(t);
  const [hs, x, p, d, w] = await Promise.all(WAVES.map(v => moVals(v, ts)));
  return ts.map((t, k) => ({ t, hs: hs[k], x: x[k], p: p[k], d: d[k], w: w[k] })).filter(q => q.x != null && q.hs != null); };
// The waves at any hour, eased between the model's steps (directions the short way round); null outside the model's range.
const waveAt = (W, T) => { const i = (W ?? []).findIndex(q => q.t >= T); if (i < 0) return null; const b = W[i]; if (b.t === T) return b; if (i < 1 || b.t - W[i - 1].t > 4 * HOUR) return null;
  const a = W[i - 1], f = (T - a.t) / (b.t - a.t), mix = k => (a[k] == null || b[k] == null ? a[k] ?? b[k] : a[k] + (b[k] - a[k]) * f);
  const dd = a.d == null || b.d == null ? null : ((((b.d - a.d) % 360) + 540) % 360) - 180;
  return { t: T, hs: mix("hs"), x: mix("x"), p: mix("p"), w: mix("w"), d: dd == null ? a.d ?? b.d : (a.d + dd * f + 360) % 360 }; };
// Put the Met Office waves into each hour. Open-Meteo's (kept in h.om) stand in only once the Met Office waves have failed
// or don't reach that far; while they're still loading the hour shows no waves rather than the rougher numbers.
let wavesPending = false;
const applyWaves = d => { for (const h of d.hours ?? []) { const q = waveAt(d.waves, h.t), o = q ?? (wavesPending ? null : h.om ?? null);
  Object.assign(h, { hs: o?.hs ?? null, x: o?.x ?? null, p: o?.p ?? null, d: o?.d ?? null, w: o?.w ?? null, wsrc: q ? "mo" : o ? "om" : null }); } };
// Highs and lows pinned down with the 15-minute sea level: 5 readings around each turn found in the hourly levels,
// and the top of a parabola through the highest (or lowest) and its neighbours. Turns already pinned down are kept.
const Q = 15 * 60000;
const sharpen = async (tt, old = []) => {
  const keep = tt.map(p => old.find(o => o.q && o.k === p.k && Math.abs(o.t - p.t) < 90 * 60000) ?? null), todo = tt.filter((p, i) => !keep[i]);
  const ts = todo.flatMap(p => { const c = Math.round(p.t / Q) * Q; return [-2, -1, 0, 1, 2].map(k => c + k * Q); }), vals = ts.length ? await moVals("zos15", ts) : [];
  let j = 0;
  return tt.map((p, i) => { if (keep[i]) return keep[i]; const v = vals.slice(j * 5, j * 5 + 5), t0 = ts[j * 5]; j++;
    if (v.some(x => x == null)) return p;
    const m = v.indexOf(p.k > 0 ? Math.max(...v) : Math.min(...v)); if (m < 1 || m > 3) return p;
    const a = v[m - 1], b = v[m], c = v[m + 1], bend = a - 2 * b + c, x = bend ? (a - c) / (2 * bend) : 0;
    return { t: Math.round(t0 + (m + x) * Q), h: b - (a - c) * x / 4, k: p.k, q: 1 }; }); };

let D = null; // the loaded forecast
const CACHE = BEACH.cache; // bump when the stored data changes shape
const save = d => { try { localStorage.setItem(CACHE, JSON.stringify(d)); } catch {} };
const restore = () => { try { const d = JSON.parse(localStorage.getItem(CACHE)); return d && d.at ? d : null; } catch { return null; } };

// NOAA tide predictions (US beaches): hourly heights and the exact high and low waters, above MLLW, in one request each.
const NOAA = "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?application=TidalCompass&datum=MLLW&time_zone=gmt&units=metric&format=json&station=";
const ymd = t => new Date(t).toISOString().slice(0, 10).replace(/-/g, "");
const noaaT = x => Date.parse(x.replace(" ", "T") + ":00Z");
const noaaTides = async (from, to) => { const q = `${NOAA}${BEACH.noaa}&begin_date=${ymd(from)}&end_date=${ymd(to + DAY)}&product=predictions&interval=`;
  const [h, hl] = await Promise.all([getJson(q + "h"), getJson(q + "hilo")]);
  const zs = (h.predictions ?? []).map(p => ({ t: noaaT(p.t), h: p.v === "" ? null : num(+p.v) })).filter(p => p.h != null && p.t >= from);
  const tt = (hl.predictions ?? []).map(p => ({ t: noaaT(p.t), h: p.v === "" ? null : num(+p.v), k: p.type === "H" ? 1 : -1, q: 1 })).filter(p => p.h != null);
  return [zs, [], tt]; };
async function load() {
  const now = Date.now(), h0 = Math.floor(now / HOUR) * HOUR, old = D;
  const [om, mo] = await Promise.all([
    Promise.all([getJson(MARINE), getJson(SKY)]).catch(e => { console.warn("Open-Meteo", e); return null; }),
    // Sea level from 3 hours before today's midnight, so today's early tides are in the High and Low lines.
    BEACH.noaa ? noaaTides(h0 - DAY, h0 + SPAN).catch(e => { console.warn("NOAA", e); return null; }) :
    Promise.all([moSeries("zos", h0 - Math.max(10, +fmt({ hour: "numeric", hourCycle: "h23" }).format(new Date(h0)) + 3) * HOUR, h0 + 40 * HOUR), (BEACH.streams ? moSeries("vo", h0 - 3 * HOUR, h0 + 40 * HOUR) : [])])
      .then(async ([zs, vs]) => { const tt = zs.length > 20 ? turns(zs) : []; return [zs, vs, tt.length >= 3 ? await sharpen(tt).catch(() => tt) : tt]; })
      .catch(e => { console.warn("Met Office", e); return null; }),
  ]);
  const d = { at: now, hours: old?.hours ?? [], omTides: old?.omTides ?? [], level: old?.level ?? null, moTides: old?.moTides ?? null, flow: old?.flow ?? null, waves: old?.waves ?? [], src: { ...(old?.src ?? {}) } };
  if (om) {
    const [marine, air] = om, m = marine.hourly, a = air.hourly, row = new Map(m.time.map((x, n) => [x, n]));
    const A = (v, n) => num(a[v + "_ukmo_seamless"]?.[n]) ?? num(a[v + "_best_match"]?.[n]) ?? num(a[v]?.[n]);   // Met Office first
    d.hours = a.time.map((x, n) => { const k = row.get(x); return { t: x * 1000, c: A("temperature_2m", n), code: A("weather_code", n), day: A("is_day", n),
      sea: num(m.sea_surface_temperature?.[k]), om: { w: num(m.swell_wave_height?.[k]), hs: num(m.wave_height?.[k]) ?? num(m.swell_wave_height?.[k]), x: big(num(m.wave_height?.[k]) ?? num(m.swell_wave_height?.[k])),
      p: num(m.wave_period?.[k]) ?? num(m.swell_wave_period?.[k]), d: num(m.wave_direction?.[k]) ?? num(m.swell_wave_direction?.[k]) }, k: A("wind_speed_10m", n), g: A("wind_gusts_10m", n), from: A("wind_direction_10m", n), uv: A("uv_index", n), hpa: A("pressure_msl", n), vis: (BEACH.visModel ? num(a["visibility_" + BEACH.visModel]?.[n]) : null) ?? A("visibility", n) }; });
    d.omTides = turns(m.time.map((x, n) => ({ t: x * 1000, h: num(m.sea_level_height_msl?.[n]) })).filter(p => p.h != null));
    d.omLevel = m.time.map((x, n) => ({ t: x * 1000, h: num(m.sea_level_height_msl?.[n]) })).filter(p => p.h != null && p.t > now - 8 * HOUR && p.t < now + 40 * HOUR);
    d.src.om = now;
  }
  if (mo) {
    const [zs, vs, tt] = mo;
    if (tt.length >= 3 && (vs.length > 20 || !BEACH.streams)) { d.moTides = tt; d.level = zs; d.flow = BEACH.streams ? vs.map(p => ({ t: p.t, v: p.h })) : null; d.src.mo = now; d.moEnd = null; if (BEACH.noaa) d.src.noaa = now; }
  }
  if (!d.level && d.omLevel) d.level = d.omLevel;
  // Waves from the last load stay until today's arrive (loadWaves, straight after the first picture).
  if (!d.waves.length) wavesPending = true;
  applyWaves(d);
  if (!om && !mo && !old) throw new Error("No forecast");
  D = d; save(d);
}
// The Met Office waves for the next 40 hours, every 2 hours; loaded after the tides so the page appears sooner.
async function loadWaves() {
  const st = BEACH.wavStep ?? 2, h0 = Math.floor((Date.now() - 2 * HOUR) / (st * HOUR)) * st * HOUR, wv = await moWaves(h0, h0 + 42 * HOUR, st).catch(e => { console.warn("Met Office waves", e); return []; });
  wavesPending = false;
  if (wv.length >= 6) { D.waves = wv; D.src.wav = Date.now(); } else if (D.src.wav && Date.now() - D.src.wav > 6 * HOUR) D.waves = [];
  // No Open-Meteo at all: still show the Met Office waves, hour by hour.
  if (!D.hours.length && D.waves.length) for (let t = D.waves[0].t; t <= D.waves[D.waves.length - 1].t; t += HOUR) D.hours.push({ t });
  applyWaves(D); save(D);
}
// Then the rest of the Met Office forecast, to 5 days ahead, every 2 hours, in the background.
async function extend() {
  // NOAA beaches: the tide already reaches 5 days; only the rest of the waves (global model, every 3 hours) is left.
  if (BEACH.noaa) { if (!D) return; const end = Math.floor(Date.now() / HOUR) * HOUR + SPAN + 3 * HOUR, wFrom = D.waves?.length ? D.waves[D.waves.length - 1].t + 3 * HOUR : Math.floor((Date.now() - 2 * HOUR) / (3 * HOUR)) * 3 * HOUR;
    if (wFrom >= end) return; const wv = await moWaves(wFrom, end, 3).catch(() => []); wavesPending = false; if (wv.length) { D.waves = [...D.waves, ...wv]; D.src.wav ??= Date.now(); applyWaves(D); save(D); } return; }
  if (!D?.level?.length || (BEACH.streams && !D.flow?.length) || !D.src.mo) return;
  const from = Math.max(D.level[D.level.length - 1].t, D.flow?.length ? D.flow[D.flow.length - 1].t : 0) + 2 * HOUR, to = Math.floor(Date.now() / HOUR) * HOUR + SPAN + 2 * HOUR;
  if (from >= to) return;
  const wFrom = (D.waves?.length ? D.waves[D.waves.length - 1].t : from) + 3 * HOUR;
  const [zs, vs, wv] = await Promise.all([moSeries("zos", from, to, 2), BEACH.streams ? moSeries("vo", from, to, 2) : [], wFrom < to ? moWaves(wFrom, to, 3).catch(() => []) : []]);
  if (wv.length) { D.waves = [...(D.waves ?? []), ...wv]; applyWaves(D); }
  if (zs.length < 6 || (BEACH.streams && vs.length < 6)) { save(D); return; }
  D.level = [...D.level, ...zs]; if (BEACH.streams) D.flow = [...D.flow, ...vs.map(p => ({ t: p.t, v: p.h }))];
  const tt = turns(D.level); if (tt.length >= 3) D.moTides = await sharpen(tt, D.moTides ?? []).catch(() => tt);
  save(D);
}

// Heights above chart datum, the zero of tide tables. The Met Office level is relative to the model's mean level;
// Deal's mean sea level is 3.52m above chart datum (Channel Coastal Observatory). Checked against the tide table for 18-20 Dec 2026,
// the model's highs and lows sat on average 0.31m lower again (lows more, highs less, and it includes the weather), so 3.85m in all.
const CD = BEACH.cd ?? 0, aboveCD = h => (h + CD).toFixed(1) + "m";
// Llançà: no chart datum to hand and a tide of only centimetres, so heights are shown in cm above (+) or below (−)
// the average level over the forecast.
const meanLevel = () => { const L = D?.level ?? []; return L.length ? L.reduce((n, p) => n + p.h, 0) / L.length : 0; };
const cmMean = h => { const c = Math.round((h - meanLevel()) * 100); return (c > 0 ? "+" : c < 0 ? "−" : "") + Math.abs(c) + "cm"; };
const tideH = h => (BEACH.bigTide ? aboveCD(h) : cmMean(h));

// ---------- Moon phase (worked out on the phone; no data source) ----------
// Age of the moon in days since new moon, from a known new moon (6 Jan 2000 18:14 UTC) and the mean month of 29.53 days.
const SYN = 29.530588853, moonAge = T => { const a = ((T - Date.UTC(2000, 0, 6, 18, 14)) / DAY) % SYN; return a < 0 ? a + SYN : a; };
const moonName = a => ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"][Math.floor(((a / SYN) * 8 + 0.5)) % 8];
// The moon drawn as seen from the UK: lit on the right while waxing, on the left while waning.
const moonSVG = a => { const p = a / SYN, k = Math.cos(2 * Math.PI * p), r = 17, rx = Math.abs(k) * r, wax = p < 0.5;
  const lit = `M0 ${-r}A${r} ${r} 0 0 ${wax ? 1 : 0} 0 ${r}A${rx.toFixed(2)} ${r} 0 0 ${(wax ? k < 0 : k > 0) ? 1 : 0} 0 ${-r}Z`;
  return `<circle r="${r}" fill="#20243F"/><path d="${lit}" fill="#FFF6D5"/><circle r="${r}" fill="none" stroke="#20243F" stroke-width="1.5"/>`; };
// Draft wording (for William to rewrite). Spring tides at Deal come about 1-2 days after new and full moon, neaps 1-2 days after the half moons.
const moonTide = (a, day) => { const half = SYN / 2, d = a % half, phase = a < half ? "new moon" : "full moon", next = a < half ? "full moon" : "new moon";
  const quarter = a < half ? "first quarter" : "last quarter", m = `${day} ${moonName(a).toLowerCase().replace(/ moon$/, "")} moon`;
  if (d < 3.5) return `${m} lines up with the sun, so these are strong spring tides: higher highs, lower lows and the strongest streams. Strong springs peak a day or two after the ${phase}.`;
  if (d < 5.5) return `${m} means strong spring tides are easing after the ${phase}. The range and the streams get smaller each day towards weak neaps, which follow the ${quarter} moon.`;
  if (d < 9.5) return `${m} pulls at right angles to the sun, so these are weak neap tides: a small range and gentler streams. Weak neaps are at their weakest a day or two after the ${quarter} moon.`;
  if (d < 13) return `${m} means tides are building from weak neaps towards strong springs. The range and the streams grow each day towards the ${next}.`;
  return `${m} means the ${next} is close, so strong spring tides are coming: higher highs, lower lows and stronger streams over the next few days.`; };
// "Today's", "Tomorrow's" or the weekday ("Monday's") for the day being shown, in UK time.
const dayWord = T => { const k = t => new Date(t).toLocaleDateString("en-GB", { timeZone: ZONE }), n = Date.now();
  return k(T) === k(n) ? "Today's" : k(T) === k(n + DAY) ? "Tomorrow's" : new Date(T).toLocaleDateString("en-GB", { weekday: "long", timeZone: ZONE }) + "'s"; };

// ---------- Rules (ported from the widget) ----------
const hourAt = T => (D?.hours ?? []).filter(h => h.t <= T && T - h.t < 2 * HOUR).pop() ?? null;
const tidesOf = () => D?.moTides ?? D?.omTides ?? [];
// The sea level now, from the hourly levels (relative, so chart datum does not matter).
const levelAt = T => { const L = D?.level ?? []; const i = L.findIndex(p => p.t >= T); if (i < 1) return null; const a = L[i - 1], b = L[i]; return a.h + (b.h - a.h) * (T - a.t) / (b.t - a.t || 1); };
// Today's tidal coefficient, 20 (deepest neaps) to 120 (biggest springs): today's largest rise or fall against the smallest and largest
// in the last 15 days and next 3 days. From Open-Meteo's sea level, the only source with 18 days.
const coefOf = T => { const tt = D?.omTides ?? []; if (tt.length < 8 || (tt[tt.length - 1].t - tt[0].t) / DAY < 12) return null;
  const rs = tt.slice(1).map((p, i) => ({ t: (p.t + tt[i].t) / 2, r: Math.abs(p.h - tt[i].h) })), all = rs.map(x => x.r), lo = Math.min(...all), hi = Math.max(...all);
  const today = rs.filter(x => dayKey(x.t) === dayKey(T)).map(x => x.r); if (!today.length || hi - lo < 0.05) return null;
  return Math.round(20 + 100 * (Math.max(...today) - lo) / (hi - lo)); };

// Deal's tidal stream rule (William): north from HW-2h to HW+4h, then south until the next HW-2h.
// The turn south was HW+4h30 until 23 Dec 2026, when William settled on HW+4h (published sources average about HW+3h55).
const DEAL_S = 4;
// William (23 Dec): every stream time comes with this caveat (rulebook P14).
const STREAM_DISC = "Tidal stream times are approximate and can vary by an hour or so either side, especially in strong wind.";
const WIND_DISC = "The wind you feel may differ from the forecast. Cliffs, buildings and the shape of the land can block it, funnel it or make it swirl.";
const SWELL_DISC = "Waves come in sets of different sizes. They also change with the seabed beneath them, which varies along the beach and with the tide: a steep shelf makes waves break harder than a gentle slope.";
const SLACK_DISC = "Around slack water, the stream may turn earlier or later than shown.";
const TIDE_DISC = "High and low water times are predictions. Air pressure and wind can make them earlier or later, and the water higher or lower.";
// It builds for about 3 h after slack, then eases for about 3 h to the next slack. v is its share of the top speed, 0 to 1.
const ruleStream = T => { const hw = tidesOf().filter(p => p.k > 0), i = hw.findLastIndex(p => p.t - 2 * HOUR <= T); if (i < 0) return null;
  const x = (T - hw[i].t) / HOUR, cycle = hw[i + 1] ? (hw[i + 1].t - hw[i].t) / HOUR : 12.42, end = cycle - 2; if (x >= end) return null;
  const v = x < DEAL_S ? Math.sin(Math.PI * (x + 2) / (DEAL_S + 2)) : Math.sin(Math.PI * (x - DEAL_S) / (end - DEAL_S));
  return { v: Math.max(0, Math.min(1, v)), north: x < DEAL_S, turn: hw[i].t + (x < DEAL_S ? DEAL_S : end) * HOUR }; };
// The stream: direction and turn from the rule; strength from the Met Office current when it agrees on direction (full = 0.9 m/s, about 1.8 kn).
// Without a rule, the Met Office current alone.
const streamAt = T => { if (!BEACH.streams) return null; const f = D?.flow, r = BEACH.rule ? ruleStream(T) : null, inF = f && f.length >= 2 && T >= f[0].t && T <= f[f.length - 1].t;
  const vAt = () => { const i = Math.max(1, f.findIndex(p => p.t >= T)), a = f[i - 1], b = f[i]; return [i, a.v + (b.v - a.v) * (T - a.t) / ((b.t - a.t) || 1)]; };
  if (r && inF) { const [, v] = vAt(); return { ...r, v: (v > 0) === r.north ? Math.max(0, Math.min(1, Math.abs(v) / VMAX)) : r.v }; }
  if (r || !inF) return r;
  const [i, v] = vAt(); let turn = null, pv = v, pt = T;
  for (let k = i; k < f.length && turn == null; k++) { const q = f[k]; if (pv * q.v < 0) turn = pt + (q.t - pt) * pv / (pv - q.v); pv = q.v; pt = q.t; }
  return { v: Math.max(0, Math.min(1, Math.abs(v) / VMAX)), north: v > 0, turn: turn ?? T + 6 * HOUR }; };
// William (23 Dec): never show a stream speed. Say where the stream is in its cycle between its two slack waters instead:
// slack water (slowest), speeding up, at max speed, slowing down, then slack water again as it turns. The run between two slacks
// isn't always 6 hours, so each stage is a share of this run: slack water around each turn, then thirds.
// William (23 Dec): slack is short on strong springs (sometimes just 5 min) and longer on weak neaps (around 45 min), so the
// slack window follows the tidal coefficient: 5 min in all at 120, 45 min at 20 (half of it either side of the turn); 30 min if unknown.
// Speeds are still used behind the scenes (arrow size, warning levels).
const STAGE = ["slack water", "speeding up", "at max speed", "slowing down"];
const streamStart = (st, T) => { for (let n = 1; n <= 60; n++) { const t = T - n * HOUR / 6, p = streamAt(t); if (!p || p.north !== st.north) return p ? Math.min(p.turn, T) : t; } return st.turn - 6.2 * HOUR; };
const SLACK_HALF = new Map(), slackHalf = T => { const k = Math.floor(T / DAY); if (SLACK_HALF.has(k)) return SLACK_HALF.get(k); const c = BEACH.bigTide ? coefOf(T) : null;
  const h = (c == null ? 15 : Math.max(2.5, Math.min(22.5, 22.5 - (c - 20) * 0.2))) * HOUR / 60; if (c != null) SLACK_HALF.set(k, h); return h; };
const streamStage = (st, T) => { if (!st) return null; const a = streamStart(st, T), f = (T - a) / ((st.turn - a) || 1), h = slackHalf(T);
  return T - a < h || st.turn - T < h ? 0 : f < 1 / 3 ? 1 : f > 2 / 3 ? 3 : 2; };
const stageWord = (st, T) => STAGE[streamStage(st, T)];
const tideAt = T => { const all = tidesOf(), i = all.findIndex(p => p.t > T); if (i < 1) return null; const a = all[i - 1], b = all[i];
  const f = (1 - Math.cos(Math.PI * (T - a.t) / (b.t - a.t))) / 2; return { rising: b.k > 0, full: b.k > 0 ? f : 1 - f, next: b }; };

// Sea state by rule of thumb. Deal faces east: north is to the left along the shore; + along the shore is south, + onshore is toward the beach.
const seaState = (h, st) => { if (!h || h.k == null) return null;
  const rad = d => (d ?? 0) * Math.PI / 180, sw = h.w ?? 0, k = h.k, wx = Math.cos(rad(h.from - ROT)) * k, wy = Math.sin(rad(h.from - ROT)) * k;
  const sx = st ? (st.north ? -st.v : st.v) : 0, swx = h.d != null ? Math.cos(rad(h.d - ROT)) : 0;
  if ((k >= 25 && wy > -0.37 * k) || sw >= 2) return ["Rough", "Rough: a big sea", 4];   // a strong offshore wind leaves the water by the beach flat
  if (wx * sx < 0 && Math.abs(wx) >= 8 && Math.abs(sx) >= 0.4) return ["Choppy", "Choppy: wind against tide", 3];
  if (swx * sx < -0.25 && sw >= 0.5 && Math.abs(sx) >= 0.4) return ["Steep", "Steep: swell against tide", 2];
  if (wy >= 10) return ["Messy", "Messy: onshore wind", 2];
  if (k < 6 && sw < 0.3) return ["Calm", "Flat calm", 0];
  if (wy <= -6 && sw < 1) return ["Clean", "Clean: offshore wind", 0];
  if (wx * sx > 0 && Math.abs(wx) >= 8) return ["Smooth", "Smooth: wind with tide", 1];
  return sw >= 1 ? ["Lively", "Lively: swell running", 2] : ["Fair", "Fair: moderate sea", 1]; };
// Sea colours from the horizon to the shallows (deep blue, turquoise, pale aqua), calm to rough: deeper, then greyer.
const WATER = [["#2C7DB5", "#33B8C6", "#9BE6D6"], ["#2A72A8", "#2EA9BC", "#86DACF"], ["#24659A", "#2896AE", "#72C9C4"], ["#215A8A", "#25869E", "#62B6B6"], ["#3E5D73", "#4F8494", "#86A9AC"]];

const streamHTML = (st, T) => !st ? "<b>Streams</b> <span>–</span>" : `<b>Streams</b> <span>flowing ${sAbbr(st.north)} · slack in ${until(st.turn - T)}, then ${sAbbr(!st.north)}</span>`;
// Tide box: rising or falling, time to the next high or low, and how far the sea will rise or fall by then (Met Office levels).
const tideHTML = (td, T) => { if (!td) return "<b>Tide</b> <span>–</span>";
  const now = levelAt(T), dh = now != null && td.next.h != null ? Math.abs(td.next.h - now) : null;
  return `<span><b>Tide</b> ${td.rising ? "rising" : "falling"}</span><span>${td.rising ? "High in " : "Low in "}${until(td.next.t - T)}</span>` +
    (dh != null && dh >= 0.05 ? `<span>Sea will ${td.rising ? "rise" : "fall"} ${dh.toFixed(1)}m</span>` : ""); };

// ---------- Drawing ----------
const arrowPts = (x0, y0, x1, y1, th, hd) => { const L = Math.hypot(x1 - x0, y1 - y0) || 1, u = [(x1 - x0) / L, (y1 - y0) / L], n = [-u[1], u[0]], b = [x1 - u[0] * hd, y1 - u[1] * hd], at = (p, s) => [p[0] + n[0] * s, p[1] + n[1] * s];
  return [at([x0, y0], th / 2), at(b, th / 2), at(b, hd * 0.75), [x1, y1], at(b, -hd * 0.75), at(b, -th / 2), at([x0, y0], -th / 2)]; };
const path = pts => pts.map(([x, y], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("") + "Z";
// A person standing seen from behind (wetsuit), in a 100 x 240 box: smooth curves, mirrored left and right.
const TORSO = "M50 40C55 40 57 41 57.5 44C64 47 74 47 79 51C84 55 85 62 83 70C80 76 76 80 74 86C73 98 71.5 108 71.5 116C71.5 124 73.5 130 73.5 140L26.5 140C26.5 130 28.5 124 28.5 116C28.5 108 27 98 26 86C24 80 20 76 17 70C15 62 16 55 21 51C26 47 36 47 42.5 44C43 41 45 40 50 40Z", LEGS = "M50 126C60 126 70 126 72.5 127C73.5 131 73.5 135 73.5 138C73.5 160 70.5 182 69.5 200C69 212 68.5 222 67.5 229C70 232 69 237 64 237.5C60 238 57 237 56.5 233C56.5 222 57 210 56.5 196C56 176 55 156 53 144C52 140 51 139 50 139C49 139 48 140 47 144C45 156 44 176 43.5 196C43 210 43.5 222 43.5 233C43 237 40 238 36 237.5C31 237 30 232 32.5 229C31.5 222 31 212 30.5 200C29.5 182 26.5 160 26.5 138C26.5 135 26.5 131 27.5 127C30 126 40 126 50 126Z";

function drawScene(T) {
  const el = $("scene"), svg = $("sceneSvg"), w = Math.round(el.clientWidth), h = Math.round(el.clientHeight);
  if (!w || !h) return;
  const hr = hourAt(T), td = tideAt(T), rad = d => d * Math.PI / 180;
  let st = streamAt(T); const q = new URLSearchParams(location.search); if (BEACH.streams && q.has("streamv")) st = { v: +q.get("streamv"), north: q.get("dir") !== "s", turn: T + 3 * HOUR }; // for design checks
  const sea = seaState(hr, st);
  const M = 8, stripH = Math.round(Math.max(38, h * 0.1)), topH = BEACH.streams ? stripH : 0, race = raceAt(T), rip = race ? null : ripRisk(hr), ripH = Math.round(stripH * 0.72), ripTop = M + (topH ? topH + 6 : 0), top = rip || race ? ripTop + ripH : M + topH;   // the Streams strip (and the rip warning under it)
  const bend = Math.min(9, h * 0.025), base = h * (EYES ? 0.67 : 0.7), shore = base - 8 * (1 - (td?.full ?? 0.5)); // the waterline: lower as the tide comes in
  const yAt = x => shore + bend * Math.sin(Math.PI * x / w * 1.4 - 0.5);
  const curve = Array.from({ length: 25 }, (_, i) => [i * w / 24, yAt(i * w / 24)]);
  const water = WATER[sea ? sea[2] : 1], out = [];
  out.push(`<defs><linearGradient id="sea" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="${shore.toFixed(0)}"><stop offset="0" stop-color="${water[0]}"/><stop offset="0.6" stop-color="${water[1]}"/><stop offset="1" stop-color="${water[2]}"/></linearGradient></defs>`);
  out.push(`<rect width="${w}" height="${h}" fill="${C.sand}"/>`);
  out.push(`<path d="M0 0L${w} 0${curve.slice().reverse().map(([x, y]) => "L" + x.toFixed(1) + " " + y.toFixed(1)).join("")}Z" fill="url(#sea)"/>`);
  // Surface texture: fine streaky light and shade (stretched noise), finer toward the horizon, plus soft ripple lines.
  {
    const seaD = `M0 0L${w} 0${curve.slice().reverse().map(([x, y]) => "L" + x.toFixed(1) + " " + y.toFixed(1)).join("")}Z`;
    const rnd = s => { const x = Math.sin(s * 57.3 + 19.1) * 43758.5453; return x - Math.floor(x); };
    // The texture is drawn once as a picture that tiles seamlessly side to side, so it can drift with the stream cheaply.
    const W = Math.round(w), H = Math.ceil(shore);
    const tile = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}"><filter id="l" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.008 0.11" numOctaves="3" seed="7" stitchTiles="stitch"/><feColorMatrix type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 2.2 -1.05"/></filter><filter id="d" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.006 0.07" numOctaves="2" seed="21" stitchTiles="stitch"/><feColorMatrix type="matrix" values="0 0 0 0 0.05  0 0 0 0 0.2  0 0 0 0 0.35  0 0 0 -2.2 1.15"/></filter><rect width="${W}" height="${H}" filter="url(#d)" opacity="0.35"/><rect width="${W}" height="${H}" filter="url(#l)" opacity="0.45"/></svg>`;
    const img = `data:image/svg+xml,${encodeURIComponent(tile)}`;
    const rip = [];
    for (let i = 0; i < 46; i++) { const u = Math.pow(rnd(i), 0.8), y = top + (shore - top - 10) * u, x = rnd(i + 99) * W, L = 10 + 34 * u * (0.6 + rnd(i + 7)), c = 1 + 1.5 * u;
      for (const o of [-W, 0, W]) rip.push(`M${(x + o - L / 2).toFixed(1)} ${y.toFixed(1)}Q${(x + o).toFixed(1)} ${(y - c).toFixed(1)} ${(x + o + L / 2).toFixed(1)} ${y.toFixed(1)}`); }
    out.push(`<defs><clipPath id="seaClip"><path d="${seaD}"/></clipPath></defs><g clip-path="url(#seaClip)"><g id="drift">` +
      [-W, 0, W].map(o => `<image href="${img}" x="${o}" y="0" width="${W}" height="${H}" preserveAspectRatio="none"/>`).join("") +
      `<path d="${rip.join("")}" fill="none" stroke="#FFFFFF" stroke-width="1.1" stroke-linecap="round" opacity="0.28"/></g></g>`);
    G.drift = null;   // the sea surface itself stays put: the rolling swell is the water's movement
  }

  // Swell (navy shadows only): soft broad bands, the troughs between swell lines as wide, blurred navy bands, like light
  // and shade on a swell. The bands lie across the way the swell travels (from its forecast direction, seen from the
  // beach looking out to sea, north to the left). Near the shore they swing round toward the beach, as real swell bends
  // (refracts) in shallow water.
  G.sw = null;
  if ((hr?.x ?? 0) >= 0.1) {
    const q2 = new URLSearchParams(location.search), dd = q2.has("swdir") ? +q2.get("swdir") : hr.d; // ?swdir= for design checks
    const hgt = Math.min(hr.x ?? hr.w * 1.8, 4), per = hr.p ?? 7;
    // Travel direction on screen (x: toward the south, y: toward the beach). Swell can only reach Deal from the sea,
    // so anything pointing away from the beach is treated as running along the shore.
    const tx = dd != null ? Math.cos(rad(dd - ROT)) : 0, ty = dd != null ? Math.max(0.35, Math.sin(rad(dd - ROT)) * 0.75) : 1;
    const m0 = Math.max(-1, Math.min(1, -tx / ty));        // slope of the crests far out: square to the way the swell travels
    // The gap between shadows grows in step with the period (William): 40 / period bands down the sea, so 8s gives 5 and 4s gives 10.
    const n = Math.max(2.2, Math.min(12, 40 / per)), gap = (shore - top - 14) / n, extra = Math.ceil(Math.abs(m0) * w / 2 / gap) + 1;
    // The bands roll in toward the beach: one band arrives every half wave period (sped up for the screen, but longer
    // periods still arrive less often). ph counts the bands that have arrived; each band keeps its own shape as it moves.
    const bands = (ph, foam) => { const cyc = Math.floor(ph), fr = ph - cyc, d = [];
      for (let k = -extra; k < n + extra; k++) { const s0 = (k + fr + 0.1) / (n + 0.1); if (s0 > 1.02) continue;
        const sc = Math.max(0, Math.min(1, s0)), y = top + (shore - top - 14) * Math.sign(s0) * Math.pow(Math.abs(s0), 1.3);
        const f = 0.35 + 0.65 * sc, th = gap * 0.4 * f, am = (2 + hgt * 1.5) * f, id = k - cyc;
        const edge = dy => Array.from({ length: 25 }, (_, i) => { const x = -20 + (w + 40) * i / 24, yb = y + dy, near = Math.max(0, Math.min(1, (yb - top) / (shore - top)));
          const m = m0 * (1 - 0.75 * Math.pow(near, 1.5));            // refraction: crests turn parallel to the beach close in
          return [x, Math.min(yAt(x) - 6, yb + m * (x - w / 2) + am * Math.sin(2 * Math.PI * x / (w * 0.9) + id * 2.3))]; });
        if (!foam) d.push(path([...edge(0), ...edge(th).reverse()]));
        else if (s0 >= foam.from) { const e = edge(th * 0.9);   // whitewater: the crisp front line, or the lace trailing behind it (seaward)
          d.push(foam.lace ? path([...edge(th * 0.9 - gap * 0.5 * f), ...e.slice().reverse()]) : e.map(([x, y], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("")); } }
      return d.join(""); };
    G.sw = { bands, ph: G.sw?.ph ?? 0, per, hgt };
    out.push(`<defs><filter id="swB" x="-10%" y="-60%" width="120%" height="220%"><feGaussianBlur stdDeviation="${(14 + hgt * 3).toFixed(1)} ${(3 + hgt * 1.5).toFixed(1)}"/></filter></defs>`);
    // Whitewater (William, 19 Dec: practice, ?ww=off hides it). Drawn from aerial photos: whitewater is the brightest thing on the
    // sea, opaque white with a crisp, lumpy leading edge; behind it the foam breaks into lacy streaks and holes, stretched along
    // the crest, fading over about a third of the gap to the next wave. Surf: broken white bands on the swell lines in the break
    // zone near the shore. Race: no tidy lines, but many short, steep crests breaking all over the race, each a sharp white cap
    // with a lacy streak trailing behind it, over a net of drifting foam streaks lined up with the stream.
    // Live since v=101 (William: "better for now"): in a tide race when it's lively or rougher, and at the shore when waves reach 1m.
    { const wq = new URLSearchParams(location.search), ww = (wq.get("ww") ?? "F").toUpperCase(), zone = wq.get("zone") ?? (BEACH.race ? "race" : "shore");
      G.ww = null;
      if (ww === "F" && (wq.has("lv") || (zone === "race" ? (race?.lv ?? 0) >= 1 : hgt >= 1))) { lv = Math.round(wq.has("lv") ? +wq.get("lv") : zone === "race" ? (race?.lv ?? 2) : Math.max(0, Math.min(3, (hgt - 0.6) * 1.5)));
        const rnd = i => { const x = Math.sin(i * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
        // Lace: sharp-edged foam with dark holes, stretched along the crest (no blur, so it never reads as mist).
        out.push(`<defs><filter id="wwLace" x="-5%" y="-30%" width="110%" height="160%"><feTurbulence type="fractalNoise" baseFrequency="0.018 0.11" numOctaves="3" seed="21" result="n"/>
          <feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  7 0 0 0 -2.9" result="m"/><feComposite in="SourceGraphic" in2="m" operator="in"/></filter>
          <filter id="wwField" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.02 0.09" numOctaves="3" seed="8" result="n"/>
          <feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  6 0 0 0 -2.05"/></filter>
          <filter id="wwEdge" x="-5%" y="-50%" width="110%" height="200%"><feTurbulence type="fractalNoise" baseFrequency="0.05 0.2" numOctaves="2" seed="5" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G"/></filter></defs>`);
        if (zone === "shore") {
          const brk = 0.22 + 0.07 * lv;   // the break zone: the last part of the sea before the waterline, wider in bigger surf
          G.ww = { kind: "shore", brk };
          // Surf: whitewater bands parallel to the waterline (waves have turned to face the beach by the time they break). Each band
          // has a crisp bright front and lacy foam behind it; it rolls in from the outer break and thins out into the shallows.
          const nb = 2 + lv, dMax = (shore - top) * brk, Wb = (shore - top) * (0.05 + 0.012 * lv), xs = Array.from({ length: 33 }, (_, i) => -10 + (w + 20) * i / 32);
          const jag = (k, j) => Math.sin(j * 1.7 + k * 3.1) * 2.2 + Math.sin(j * 0.63 + k) * 3;
          const band = k => { const fr = xs.map((x, j) => [x, yAt(x) - 4 + jag(k, j)]), bk = xs.map((x, j) => [x, yAt(x) - 4 - Wb * (0.75 + 0.5 * Math.abs(Math.sin(j * 0.45 + k * 2)))]);
            return `<g class="wwb"><path d="${path([...fr, ...bk.reverse()])}" fill="#FFFFFF" filter="url(#wwLace)"/>` +
              `<path d="${fr.map(([x, y], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("")}" fill="none" stroke="#FFFFFF" stroke-width="${(3 + 0.6 * lv).toFixed(1)}" stroke-linecap="round" filter="url(#wwEdge)"/></g>`; };
          G.ww = { kind: "shore", nb, dMax };
          out.push(`<g id="wwShore" clip-path="url(#seaClip)">${Array.from({ length: nb }, (_, k) => band(k)).join("")}</g>`);
        } else {
          const dir = st ? (st.north ? -1 : 1) : 1, cx = w * (0.45 + 0.1 * dir * Math.min(1, (st?.v ?? 0) * 2)), cy = top + (shore - top) * 0.33;
          const rx = w * (0.27 + 0.04 * lv), ry = (shore - top) * (0.2 + 0.03 * lv), n = [14, 32, 52, 72][lv], caps = [];
          for (let i = 0; i < n; i++) { const a = rnd(i) * Math.PI * 2, r = Math.sqrt(rnd(i + 50)), x = cx + Math.cos(a) * r * rx, y = cy + Math.sin(a) * r * ry;
            const dep = 0.55 + 0.6 * (y - top) / Math.max(1, shore - top), L = (16 + 22 * rnd(i + 7)) * dep * (0.85 + 0.12 * lv), tail = -dir * L * (1.1 + rnd(i + 9));
            const dur = (2.2 + 1.8 * rnd(i + 13)).toFixed(1), del = (-rnd(i + 17) * 4).toFixed(1), tl = (rnd(i + 19) - 0.5) * 0.5;
            caps.push(`<g class="wwc" style="animation-duration:${dur}s;animation-delay:${del}s"><g transform="translate(${x.toFixed(1)} ${y.toFixed(1)})">` +
              `<path d="M0 ${(-L * 0.2).toFixed(1)}Q${(tail * 0.5).toFixed(1)} ${(-L * 0.16).toFixed(1)} ${tail.toFixed(1)} ${(-L * 0.03).toFixed(1)}L${tail.toFixed(1)} ${(L * 0.03).toFixed(1)}Q${(tail * 0.5).toFixed(1)} ${(L * 0.14).toFixed(1)} 0 ${(L * 0.16).toFixed(1)}Z" fill="#FFFFFF" opacity="0.9" filter="url(#wwLace)"/>` +
              `<path d="M${(-L / 2).toFixed(1)} ${(tl * L).toFixed(1)}Q0 ${(-L * 0.28).toFixed(1)} ${(L / 2).toFixed(1)} ${(-tl * L).toFixed(1)}Q0 ${(-L * 0.08).toFixed(1)} ${(-L / 2).toFixed(1)} ${(tl * L).toFixed(1)}Z" fill="#FFFFFF" stroke="#FFFFFF" stroke-width="1.6" stroke-linejoin="round" filter="url(#wwEdge)"/></g></g>`); }
          out.push(`<defs><radialGradient id="wwRg"><stop offset="0.55" stop-color="#FFF"/><stop offset="1" stop-color="#000"/></radialGradient>
            <mask id="wwRM" maskUnits="userSpaceOnUse" x="0" y="0" width="${w}" height="${h}"><ellipse cx="${cx.toFixed(0)}" cy="${cy.toFixed(0)}" rx="${(rx * 1.2).toFixed(0)}" ry="${(ry * 1.25).toFixed(0)}" fill="url(#wwRg)"/></mask></defs>` +
            `<g mask="url(#wwRM)" opacity="${[0.45, 0.65, 0.8, 0.9][lv]}"><rect id="wwFieldR" x="${-w}" y="${top}" width="${3 * w}" height="${(shore - top).toFixed(0)}" fill="#FFFFFF" filter="url(#wwField)"/></g>` +
            `<g clip-path="url(#seaClip)">${caps.join("")}</g>`);
          G.ww = { kind: "race", v: dir * (6 + 22 * (st?.v ?? 0.3)), off: 0, w };
        } } }
    out.push(`<path id="swellBands" d="${bands(G.sw.ph)}" fill="${C.swell}" opacity="${Math.min(0.5, 0.14 + 0.1 * hgt).toFixed(2)}" filter="url(#swB)"/>`);
  }
  // Tidal stream (light blue): flat arrows lying on the sea, in rows across the whole sea, seen from above the beach:
  // further out they are smaller, squashed (foreshortened) and closer together. Left for north, right for south;
  // longer and broader as the stream runs faster.
  if (st) {
    const dir = st.north ? -1 : 1, v = st.v, d = [], y0 = top + 12, y1 = shore - 14;
    // Arrow on the sea surface: a swept-back head and a long tail that tapers and fades away behind it.
    const Lg = 46 + 64 * v, sh_ = 9 + 5 * v, hw = 30 + 14 * v, hl = 19 + 8 * v, tip = Lg / 2;
    const shape = [[tip, 0], [tip - hl * 1.15, -hw / 2], [tip - hl * 0.72, -sh_ / 2], [-Lg / 2, -sh_ * 0.16], [-Lg / 2, sh_ * 0.16], [tip - hl * 0.72, sh_ / 2], [tip - hl * 1.15, hw / 2]];
    out.push(`<defs><linearGradient id="stA" x1="${dir > 0 ? 0 : 1}" y1="0" x2="${dir > 0 ? 1 : 0}" y2="0"><stop offset="0" stop-color="${C.stream}" stop-opacity="0"/><stop offset="0.5" stop-color="${C.stream}" stop-opacity="0.75"/><stop offset="0.75" stop-color="${C.stream}"/></linearGradient></defs>`);
    // Evenly spaced rows in a staggered grid (3, 2, 3, 2 = 10 big arrows); the fifth row, on the waterline, is left out.
    // The faded tails may run under the next arrow, so only the solid front part is kept clear.
    const rows = 5, cols = 3;
    for (let r = 0; r < rows - 1; r++) { const u = r / (rows - 1), y = y0 + (y1 - y0) * u, k = Math.min(0.9 + 1.0 * u, (w / cols - 10) / (Lg * 0.75)), fore = 0.3 + 0.35 * u;
      for (let c = -1; c <= cols; c++) { const cx = w * (c + (r % 2 ? 1 : 0.5)) / cols + dir * Lg * k * 0.12;
        // Perspective: the arrow's far edge is a little narrower than its near edge.
        d.push(`<path d="${path(shape.map(([sx, sz]) => { const kz = k * (1 + 0.06 * sz / hw); return [cx + dir * sx * kz, y + sz * kz * fore]; }))}"/>`); } }
    out.push(`<g fill="url(#stA)" id="arrows">${d.join("")}</g>`);
    // The arrows drift the way the stream runs, faster as it runs faster, almost still at slack; they loop seamlessly.
    G.drift = { W: w / cols, v: dir * (3 + 30 * v), off: G.drift?.off ?? 0 };
  }
  // Tide (white): a realistic waterline. Wet sand just above the water, a thin bright edge where the water meets the sand,
  // white foam fading back into the sea, and bubbles. The foam is wider with bigger waves.
  {
    const hgt = Math.min(hr?.x ?? (hr?.w ?? 0.3) * 1.8, 4), fw = 8 + Math.min(18, hgt * 5), rnd = s => { const x = Math.sin(s * 91.7 + 47.3) * 43758.5453; return x - Math.floor(x); };
    const line = (dy, f = 0) => curve.map(([x, y]) => [x, y + dy + f * Math.sin(x / 17) + f * 0.6 * Math.sin(x / 7.3 + 1)]);
    const strip = (a, b) => path([...a, ...b.slice().reverse()]);
    out.push(`<defs><linearGradient id="wet" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#B8925A" stop-opacity="0.55"/><stop offset="1" stop-color="#B8925A" stop-opacity="0"/></linearGradient>
      <filter id="soft" x="-5%" y="-50%" width="110%" height="200%"><feGaussianBlur stdDeviation="${(fw / 5).toFixed(1)}"/></filter></defs>`);
    out.push(`<path d="${strip(line(0), line(16, 2))}" fill="url(#wet)"/>`);
    out.push(`<path d="${strip(line(-fw * 1.1, 3), line(1))}" fill="#FFFFFF" opacity="0.55" filter="url(#soft)"/>`);
    // Each band breaks at the waterline: a burst of white water that washes a little up the sand and fades. Bigger seas, bigger breaks.
    out.push(`<path id="surf" d="${strip(line(-fw * 1.6, 3), line(3, 2))}" fill="#FFFFFF" opacity="0" filter="url(#soft)"/>`);
    out.push(`<path d="${strip(line(-fw * 0.45, 2), line(1))}" fill="#FFFFFF" opacity="0.6"/>`);
    // Lacy foam: a broken line further back, where the last wave broke.
    out.push(`<path d="${line(-fw * 0.8 - 4, 2.5).map(([x, y], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("")}" fill="none" stroke="#FFFFFF" stroke-width="1.6" stroke-dasharray="14 6 4 8" opacity="0.6"/>`);
    // Bubbles: most near the edge, fewer and smaller further back.
    const bubbles = [];
    for (let i = 0; i < Math.round(w / 3); i++) { const x = rnd(i) * w, t = Math.pow(rnd(i + 500), 1.6), y = yAt(x) - 2 - t * fw * 1.3, r = (0.6 + 1.6 * rnd(i + 900)) * (1 - 0.5 * t);
      bubbles.push(`<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${r.toFixed(1)}" opacity="${(0.9 - 0.6 * t).toFixed(2)}"/>`); }
    out.push(`<g fill="#FFFFFF">${bubbles.join("")}</g>`);
    // The edge of the water on the sand: thin and bright.
    out.push(`<path d="${line(1, 0.8).map(([x, y], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("")}" fill="none" stroke="${C.tide}" stroke-width="2.2" stroke-linecap="round" opacity="0.95"/>`);
  }

  // The wind badge and the swell box, centred between the strips with equal gaps. The wind badge keeps a clear circle
  // as wide as its arrow's reach, so the arrow can point any way without touching anything else.
  const wTop = base - bend - 6, room = wTop - top; let sw;
  const R = Math.round(Math.min(w * 0.115, (room / 2 - 6) / 1.8)), L = R * 1.75, FS = Math.round(Math.min(17, w / 23, R / 2.8));   // one text size for all four boxes
  const sh = 2 * R; sw = 2 * R;
  const gap = SW2 ? (w - 4 * L) / 3 : (w - 2 * L - sw) / 3, cx = gap + L, midY = Math.round((top + wTop) / 2), sx0 = Math.round(SW2 ? w - gap - L - R : w - gap - sw), sy = Math.round(midY - sh / 2);
  // You, standing at the water's edge in the right half of the beach. The compass ring at your feet (N to the left) sits
  // in the middle of the open beach: the same space to the waterline above, the card edge below, the Tide box to the
  // left (counting the N label) and the card edge to the right.
  const bL = w / 2 - 6 + 6, bR = w - M, cr = Math.min(w * 0.25 - 40, (bR - bL - 26) / 2 - 10), px = (bL + bR) / 2 + 13;
  const wl = yAt(px) + 8, feet = (wl + h - M) / 2;
  const ph = Math.min((h - wl) * 1.25, feet - (sy + sh) - 8), sc = ph / 240, sx_ = sc * 1.1, ox = -50 * sx_;
  Object.assign(Y, { px, feet, ph, sc, sx: sx_, ox });
  // Your shadow, cast back down the beach toward us and a little to the left.
  out.push(`<defs><filter id="shad" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.2"/></filter></defs>`);
  if (!EYES) out.push(`<g transform="translate(${px.toFixed(1)} ${feet.toFixed(1)}) matrix(1 0 0.45 -0.32 0 0)" fill="#9C7A45" opacity="0.45" filter="url(#shad)" id="youShadow"></g>`);
  // Where the compass sits: at your feet, or in eye view on the open sand between the waterline and the Tide strip, in the middle.
  const tStripH = topH || stripH, cY = EYES ? Math.round((yAt(w / 2) + 10 + (h - M - tStripH - 6)) / 2) : feet, cX = EYES ? Math.round(w / 2) : px,
    cR = EYES ? Math.min(w * 0.19, (((h - M - tStripH - 6) - (yAt(w / 2) + 10)) / 2 - 17) / 0.28) : cr;
  // Eye view (William, 21 Dec): a flat compass strip across the bottom, like a heading tape, centred on the way you face
  // (out to sea) and running 90° each side to the left and right, with N NE E SE S SW W NW where they fall.
  if (EYES) { const th = tStripH, tH = Math.round(Math.max(30, th * 0.78)), y0 = h - M - th - 6 - tH, x0 = M, x1 = w - M, span = 90, ink = C.ink, f1 = v => v.toFixed(1);
    const xb = b => w / 2 + (((b - BEACH.faces + 540) % 360) - 180) / span * ((x1 - x0) / 2 - 16), NAMES8 = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"], ticks = [], labs = [];
    out.push(`<defs><clipPath id="tapeClip"><rect x="${x0}" y="${y0}" width="${x1 - x0}" height="${tH}" rx="10"/></clipPath></defs><rect x="${x0}" y="${y0}" width="${x1 - x0}" height="${tH}" rx="10" fill="#FFFFFF" fill-opacity="0.35"/>`);
    for (let d = -span; d <= span; d += 5) { const b = ((BEACH.faces + d) % 360 + 360) % 360, x = xb(b), big = Math.round(b) % 45 === 0, mid = Math.round(b) % 15 === 0;
      ticks.push(`M${f1(x)} ${y0}v${big ? 9 : mid ? 6 : 3.5}`);
      if (big) { const n = NAMES8[Math.round(b / 45) % 8]; labs.push(`<text x="${f1(x)}" y="${f1(y0 + tH - 7)}" font-weight="${n.length === 1 ? 700 : 500}" font-size="${n.length === 1 ? 15 : 12}">${n}</text>`); } }
    out.push(`<g clip-path="url(#tapeClip)"><path d="${ticks.join("")}" stroke="${ink}" stroke-width="1.4" stroke-linecap="round" opacity="0.85"/><g fill="${ink}" text-anchor="middle">${labs.join("")}</g></g>`);
    // The way you face: a small navy pointer at the middle of the strip.
    out.push(`<path d="M${w / 2 - 6} ${y0 - 1}L${w / 2 + 6} ${y0 - 1}L${w / 2} ${y0 + 7}Z" fill="${ink}"/>`); }
  // The compass on the sand, seen from behind you looking east: N to the left, S to the right, E out to sea, W behind you.
  else if (ROT === 0) { const ry = cR * 0.28, ink = C.ink;
    out.push(`<ellipse cx="${cX}" cy="${cY}" rx="${cR}" ry="${ry}" fill="none" stroke="${ink}" stroke-width="1.6" opacity="0.75"/>`);
    out.push(`<path d="M${cX - cR} ${cY}L${cX + cR} ${cY}M${cX} ${cY - ry}L${cX} ${cY + ry}" stroke="${ink}" stroke-width="1.1" opacity="0.55"/>`);
    out.push(`<path d="M${cX - cR - 14} ${cY}L${cX - cR + 1} ${cY - 6.5}L${cX - cR + 1} ${cY + 6.5}Z" fill="${ink}"/>`);
    out.push(`<text x="${cX - cR - 31}" y="${cY + 6.5}" font-size="18" font-weight="700" fill="${ink}">N</text>`);
    out.push(`<g font-size="11" font-weight="600" fill="${ink}" text-anchor="middle"><text x="${cX + cR + 9}" y="${cY + 4}">S</text><text x="${cX}" y="${cY - ry - 3}">E</text><text x="${cX}" y="${cY + ry + 12}">W</text></g>`); }
  else { // Any other beach: the same ring, turned so each letter points its true way (straight out to sea = the way the beach faces).
    const ry = cR * 0.28, ink = C.ink, at = (b, k = 1) => { const d = rad(b - BEACH.faces); return [cX + cR * k * Math.sin(d), cY - ry * k * Math.cos(d)]; };
    const [nx, ny] = at(0), [sx2, sy2] = at(180), [ex, ey] = at(90), [wx2, wy2] = at(270), f1 = v => v.toFixed(1);
    out.push(`<ellipse cx="${cX}" cy="${cY}" rx="${cR}" ry="${ry}" fill="none" stroke="${ink}" stroke-width="1.6" opacity="0.75"/>`);
    out.push(`<path d="M${f1(nx)} ${f1(ny)}L${f1(sx2)} ${f1(sy2)}M${f1(ex)} ${f1(ey)}L${f1(wx2)} ${f1(wy2)}" stroke="${ink}" stroke-width="1.1" opacity="0.55"/>`);
    // The N pointer: a small arrowhead just outside the ring, pointing north.
    const ux = nx - cX, uy = ny - cY, ul = Math.hypot(ux, uy) || 1, tx0 = nx + ux / ul * 15, ty0 = ny + uy / ul * 15, nxv = -uy / ul, nyv = ux / ul, bx = nx, by = ny;
    out.push(`<path d="M${f1(tx0)} ${f1(ty0)}L${f1(bx + nxv * 6.5)} ${f1(by + nyv * 6.5)}L${f1(bx - nxv * 6.5)} ${f1(by - nyv * 6.5)}Z" fill="${ink}"/>`);
    // Eye view has less sand: when N points mostly towards or away from you, its letter sits beside the arrowhead instead of beyond it.
    const side = EYES && Math.abs(uy) / ul > 0.5, lx = side ? tx0 + 15 : nx + ux / ul * 27, ly = side ? (ty0 + ny) / 2 : ny + uy / ul * 27 + (uy > 0 ? 2 : 0);
    out.push(`<text x="${f1(lx)}" y="${f1(ly + 6.5)}" font-size="18" font-weight="700" fill="${ink}" text-anchor="middle">N</text>`);
    // A letter that would sit under the share button (bottom right corner) goes just inside the ring instead.
    const lab = (b, t) => { let [x, y] = at(b, 1 + 9 / cR); if (x > w - 58 && y > h - 60) [x, y] = at(b, 1 - 13 / cR); return `<text x="${f1(x)}" y="${f1(y + 4)}">${t}</text>`; };
    out.push(`<g font-size="11" font-weight="600" fill="${ink}" text-anchor="middle">${lab(90, "E")}${lab(180, "S")}${lab(270, "W")}</g>`); }
  // You: plain navy with smooth edges, stretching before going in (animated below).
  if (!EYES) out.push(`<g transform="translate(${px.toFixed(1)} ${feet.toFixed(1)})" fill="${C.ink}" id="you"></g>`);
  // "Don't forget to stretch!" speech bubble by your head; tap it for the stretches (William, 20 Dec; preview with ?stretch=1).
  if (STRETCH_TIP && BEACH.pose !== "watch" && !EYES) {
    // Quiet on purpose (William): white text and a thin white outline, no fill, small, to the right of your head.
    const hx = px + 25 * sc * 1.1 + 3, hy = feet - ph + 64 * sc, bw = 70, bh = 32, x0 = Math.min(hx + 6, w - M - 3 - bw), y0 = hy - bh / 2, r = 9;
    out.push(`<g id="stretchTip" role="button" aria-label="Don't forget to stretch: show the stretches" style="cursor:pointer"><rect x="${f1_(x0 - 4)}" y="${f1_(y0 - 4)}" width="${f1_(bw + 8)}" height="${bh + 8}" fill="transparent"/>` +
      `<path d="M${f1_(x0 + r)} ${f1_(y0)}h${f1_(bw - 2 * r)}a${r} ${r} 0 0 1 ${r} ${r}v${bh - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${f1_(-(bw - 2 * r))}a${r} ${r} 0 0 1 ${-r} ${-r}v${f1_(-(bh / 2 - r - 3))}l-6 -3l6 -3v${f1_(-(bh / 2 - r - 3))}a${r} ${r} 0 0 1 ${r} ${-r}Z" fill="none" stroke="#fff" stroke-width="1" opacity="0.9"/>` +
      `<text x="${f1_(x0 + bw / 2)}" font-size="9.5" font-weight="500" fill="#fff" text-anchor="middle"><tspan y="${f1_(y0 + 12.6)}">Don't forget</tspan><tspan x="${f1_(x0 + bw / 2)}" y="${f1_(y0 + 25.4)}">to stretch!</tspan></text></g>`); }

  // No tidal streams here (Llançà): a sailing boat out on the open sea instead, heeling with the wind, sails on the side the wind blows to.
  if (false && !BEACH.streams) {   // boat removed (William, 19 Dec: "the boat devalues it"); code kept in case it comes back
    // A small yacht seen side on: navy hull with a white stripe, a little cabin, a curved mainsail on its boom and a jib,
    // a yellow flag at the masthead streaming downwind, a soft reflection and a short wake.
    // William's rule: the boat always sails at 90° to the wind (a beam reach), slowly across the sea (moved in boatStep).
    const bs = Math.max(0.42, Math.min(0.72, R / 64)), ink = C.ink;
    const a = rad((hr?.from ?? 0) - ROT), bwx = Math.cos(a), bwy = Math.sin(a);       // the way the wind blows: x along the shore (right), y towards the beach
    let cx2 = -bwy, cy2 = bwx; if (cx2 < 0 || (cx2 === 0 && cy2 > 0)) { cx2 = -cx2; cy2 = -cy2; }   // course at right angles to it
    const head = cx2 >= 0 ? 1 : -1, sx = head > 0 ? -1 : 1;                           // the drawing's bow points left; mirror it to head right
    const down = bwx >= 0 ? 1 : -1, fl = down * sx, heel = Math.min(1, (hr?.k ?? 8) / 22) * 9 * fl;   // flag and heel towards where the wind blows
    out.push(`<defs><linearGradient id="sailG" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.55" stop-color="#F4F6FA"/><stop offset="1" stop-color="#D9DEE8"/></linearGradient>
      <filter id="boatBlur" x="-20%" y="-50%" width="140%" height="200%"><feGaussianBlur stdDeviation="2.2"/></filter></defs>`);
    if (LOOK) {
      // Version 2 (?look=new), from photos of 9–10m cruising yachts: a long low white hull with a raked bow, navy sheer and
      // boot stripes, a low cabin with windows, a tall mast (about 1.25 times the hull length) a third of the way back, a
      // mainsail with a curved leech and battens on its boom, an overlapping genoa to the bow, and two crew in the cockpit.
      // Sailing across our view on a beam reach, the wind blows towards or away from us, so the boat leans in the picture
      // only as much as the wind blows across it, and the eased boom swings towards (or away from) us, so looks shorter.
      const bwxA = Math.abs(bwx), lean = Math.min(1, (hr?.k ?? 8) / 25) * 16 * bwxA * fl, toward = bwy > 0 ? 1 : -1;
      const bx = 6 + 26 * (0.62 + 0.38 * bwxA), by = -21 + 3 * toward, fly = 5 + 7 * bwxA;
      out.push(`<g id="boat"><g transform="scale(${sx} 1)">` +
        `<ellipse cx="0" cy="3" rx="46" ry="4.5" fill="${ink}" opacity="0.2" filter="url(#boatBlur)"/>` +
        `<g class="boat-rock"><g transform="rotate(${lean.toFixed(1)})">` +
        `<path d="M-10 -11L-10 -118" stroke="${ink}" stroke-width="2.4" stroke-linecap="round"/>` +
        `<path d="M-42 -11L-11 -105M-10 -118L36 -8" stroke="${ink}" stroke-width="0.6" opacity="0.55"/>` +          // forestay and backstay
        `<path d="M-8.6 -114C4 -84 ${f1_(bx - 3)} -50 ${f1_(bx)} ${f1_(by)}L-8.6 -23Z" fill="url(#sailG)" stroke="${ink}" stroke-width="1.4" stroke-linejoin="round"/>` +
        `<path d="M-8.6 -93L0.6 -91.5M-8.6 -72L${f1_(-8.6 + (bx + 8.6) * 0.52)} -70M-8.6 -50L${f1_(-8.6 + (bx + 8.6) * 0.74)} -48" stroke="${ink}" stroke-width="0.8" opacity="0.4"/>` +
        `<path d="M-10 -22L${f1_(bx + 1.5)} ${f1_(by + 0.6)}" stroke="${ink}" stroke-width="2.2" stroke-linecap="round"/>` +
        `<path d="M-11.5 -104L-42 -12Q-24 -12.8 -5 -16Q-5.5 -60 -11.5 -104Z" fill="url(#sailG)" stroke="${ink}" stroke-width="1.4" stroke-linejoin="round"/>` +
        `<path d="M-10 -118L${f1_(-10 + fly * fl)} -116.6L-10 -115Z" fill="${C.wind}" stroke="${ink}" stroke-width="1" stroke-linejoin="round"/>` +
        `<path d="M-16 -7.2L-12.5 -12.2L12 -12.2L15.5 -6.6Z" fill="#FFFFFF" stroke="${ink}" stroke-width="1.2" stroke-linejoin="round"/>` +
        `<path d="M-9.5 -10.2L7.5 -10.2" stroke="${ink}" stroke-width="1.7" stroke-linecap="round"/>` +
        `<g fill="${ink}"><circle cx="21" cy="-14.6" r="2.4"/><path d="M18.6 -12.4Q21 -13.4 23.4 -12.4L24 -7L18 -7Z"/><circle cx="29" cy="-14.2" r="2.4"/><path d="M26.6 -12Q29 -13 31.4 -12L32 -7L26 -7Z"/></g>` +   // two crew in the cockpit
        `<path d="M-45 -9Q-10 -5.4 40 -7.6L37.6 0.6Q0 2.2 -38.4 0.6Q-42.2 -3.6 -45 -9Z" fill="#FFFFFF" stroke="${ink}" stroke-width="1.5" stroke-linejoin="round"/>` +
        `<path d="M-43.6 -7.2Q-10 -3.8 39.4 -5.8" fill="none" stroke="${ink}" stroke-width="1.1"/>` +
        `<path d="M-40 -1.8Q0 -0.2 38.2 -1.8L37.6 0.6Q0 2.2 -38.4 0.6Z" fill="${ink}"/></g></g></g></g>`);
    } else
    out.push(`<g id="boat"><g transform="scale(${sx} 1)">` +
      `<ellipse cx="0" cy="7" rx="46" ry="5" fill="${ink}" opacity="0.22" filter="url(#boatBlur)"/>` +
      `<path d="M38 4Q56 6 74 3M34 8Q54 12 80 9" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" opacity="0.65"/>` +
      `<g class="boat-rock"><g transform="rotate(${heel.toFixed(1)})">` +
      `<path d="M-6 -96L-6 -2" stroke="${ink}" stroke-width="2.6" stroke-linecap="round"/>` +
      `<path d="M-3 -93C10 -66 26 -38 32 -15L-3 -15Z" fill="url(#sailG)" stroke="${ink}" stroke-width="1.8" stroke-linejoin="round"/>` +
      `<path d="M-3 -70L14 -66M-3 -46L23 -41M-3 -27L28 -24" stroke="${ink}" stroke-width="0.9" opacity="0.35"/>` +
      `<path d="M-6 -14L33 -14" stroke="${ink}" stroke-width="2.6" stroke-linecap="round"/>` +
      `<path d="M-9 -86C-17 -60 -28 -34 -39 -8C-30 -11 -20 -12 -11 -12C-12 -40 -11 -62 -9 -86Z" fill="url(#sailG)" stroke="${ink}" stroke-width="1.8" stroke-linejoin="round"/>` +
      `<path d="M-6 -96L${-6 + 16 * fl} -93L-6 -89Z" fill="${C.wind}" stroke="${ink}" stroke-width="1.2" stroke-linejoin="round"/>` +
      `<path d="M-2 -3L1 -8L18 -8L22 -3Z" fill="#FFFFFF" stroke="${ink}" stroke-width="1.4" stroke-linejoin="round"/>` +
      `<path d="M-44 -6C-20 -1 18 -1 42 -7L36 3C22 8 -20 8 -34 4Z" fill="${ink}"/>` +
      `<path d="M-41 -3.5C-20 0.5 18 0.5 40 -4.5" fill="none" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round"/></g></g>` +
      `<path d="M-44 -1Q-50 4 -56 5" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" opacity="0.8"/></g></g>`);
    // Its track: a straight line through the open sea above the badges, along the course (depth foreshortened), fading in and out at the ends.
    const yTop = 78 * bs + 4, yBot = Math.max(yTop + 4, midY - R - 6), ym = (yTop + yBot) / 2, dx = cx2;
    // Mostly along the shore: squeeze the drift towards or away from the beach so it still crosses the whole screen.
    const dy = Math.abs(dx) > 0.5 ? Math.sign(cy2) * Math.min(Math.abs(cy2) * 0.35, (yBot - yTop) / 2 / ((w / 2 + 70) / Math.abs(dx))) : cy2 * 0.35;
    const reach = t => { const ts = []; if (dx) ts.push(((dx > 0 ? w + 70 : -70) - w / 2) / dx); if (dy) ts.push(((dy > 0 ? yBot : yTop) - ym) / dy); return Math.min(...ts.map(Math.abs)); };
    const L = reach(), p0 = [w / 2 - dx * L, ym - dy * L], p1 = [w / 2 + dx * L, ym + dy * L], len = Math.hypot(p1[0] - p0[0], p1[1] - p0[1]);
    G.boat = { p0, p1, dur: Math.max(25, len / 9), u: G.boat?.u ?? 0.3, bs, yTop, yBot };
  } else G.boat = null;
  if (SEAL) out.push(`<defs><clipPath id="sealClip"><rect x="-40" y="-30" width="80" height="30"/></clipPath></defs><g id="seal"></g>`);   // a seal in the shallows (animated below)
  out.push(`<g id="gulls"></g>`);   // seagulls, animated below (under the Wind and Swell badges)

  // Wind (yellow, navy rim): one shape, a circle that runs smoothly out into a point the way the wind blows
  // (the two sides of the point are tangent to the circle).
  const windLabel = hr?.k != null ? KN(hr.k) + (hr.g != null && KN(hr.g) > KN(hr.k) ? "-" + KN(hr.g) : "") : "–", fs = FS;
  const ang = hr?.from != null && hr.k != null ? Math.atan2(Math.sin(rad(hr.from - ROT)) * 0.75, Math.cos(rad(hr.from - ROT))) : null; // seen from the beach: towards you is slightly foreshortened
  if (ang != null) {
    const a0 = Math.acos(R / L), p = t => [cx + R * Math.cos(t), midY + R * Math.sin(t)], A = p(ang + a0), B = p(ang - a0), tip = [cx + L * Math.cos(ang), midY + L * Math.sin(ang)];
    // The arrow: a yellow point whose sides run on from the circle's edge; then the circle over it with its own rim.
    out.push(`<path d="M${tip[0].toFixed(1)} ${tip[1].toFixed(1)}L${A[0].toFixed(1)} ${A[1].toFixed(1)}A${R} ${R} 0 1 1 ${B[0].toFixed(1)} ${B[1].toFixed(1)}Z" fill="${C.wind}" stroke="${C.ink}" stroke-width="2.5" stroke-linejoin="round"/>`);
  }
  out.push(`<circle cx="${cx}" cy="${midY}" r="${R}" fill="${C.wind}" stroke="${C.ink}" stroke-width="2.5"/>`);
  out.push(`<text x="${cx}" y="${midY - fs * 0.85}" text-anchor="middle" font-size="${fs}" fill="${C.ink}"><tspan font-weight="700" class="tapword">Wind</tspan><tspan x="${cx}" dy="${fs * 1.25}" font-size="${fs}">${esc(windLabel)}</tspan><tspan x="${cx}" dy="${fs * 1.25}">kn</tspan></text>`);
  // Swell (round navy badge, or the old navy box with ?swell2=0, the same size as the wind badge): Swell, the largest waves, the period.
  // William (21 Dec): same text as Wind, just the numbers: "1.5m" then "@6s"; the pop-up explains them (largest waves, period).
  const swLines = hr?.x != null ? (SW2 ? [metres(hr.x), ...(hr.p != null ? ["@" + Math.round(hr.p) + "s"] : [])] : ["up to " + metres(hr.x), ...(hr.p != null ? [Math.round(hr.p) + "s period"] : [])]) : ["–"], bx = sx0 + sw / 2;
  if (SW2) {   // round Swell badge with an arrowhead the way the swell travels, like Wind (William, 21 Dec; preview): navy, white rim = text colour
    const scy = sy + R, sa = hr?.d != null && hr?.x != null ? Math.atan2(Math.sin(rad(hr.d - ROT)) * 0.75, Math.cos(rad(hr.d - ROT))) : null;
    if (sa != null) { const a0 = Math.acos(R / L), p = t => [bx + R * Math.cos(t), scy + R * Math.sin(t)], A = p(sa + a0), B = p(sa - a0), tip = [bx + L * Math.cos(sa), scy + L * Math.sin(sa)];
      out.push(`<path d="M${tip[0].toFixed(1)} ${tip[1].toFixed(1)}L${A[0].toFixed(1)} ${A[1].toFixed(1)}A${R} ${R} 0 1 1 ${B[0].toFixed(1)} ${B[1].toFixed(1)}Z" fill="${C.swell}" stroke="#fff" stroke-width="2.5" stroke-linejoin="round"/>`); }
    out.push(`<circle cx="${bx}" cy="${scy}" r="${R}" fill="${C.swell}" stroke="#fff" stroke-width="2.5"/>`);
  } else
  out.push(`<rect x="${sx0}" y="${sy}" width="${sw}" height="${sh}" rx="${Math.round(R * 0.32)}" fill="${C.swell}"/>`);
  const sfs = fs;   // same size as the Wind badge (William)
  out.push(`<text x="${bx}" y="${sy + sh / 2 - fs * 1.25 * swLines.length / 2 + fs * 0.35}" text-anchor="middle" font-size="${fs}" fill="#fff"><tspan font-weight="700" class="tapword">Swell</tspan>${swLines.map(s => `<tspan x="${bx}" dy="${fs * 1.25}" font-size="${sfs}">${esc(s)}</tspan>`).join("")}</text>`);
  svg.setAttribute("viewBox", `0 0 ${w} ${h}`);
  svg.innerHTML = out.join("");
  // A dotted line under "Wind" and "Swell", like the other tappable labels.
  // Measured from the label's own letters (getBBox on a tspan gives the whole text block on some phones, which put the line under the numbers).
  svg.querySelectorAll(".tapword").forEach(t => { try { const tx = t.closest("text"), n = t.textContent.length, col = tx.getAttribute("fill");
    const ex = Array.from({ length: n }, (_, i) => tx.getExtentOfChar(i)), x0 = Math.min(...ex.map(e => e.x)), x1 = Math.max(...ex.map(e => e.x + e.width)), yb = Math.max(...ex.map(e => e.y + e.height));
    const b = { x: x0, width: x1 - x0, y: yb - ex[0].height, height: ex[0].height };
    svg.insertAdjacentHTML("beforeend", `<line x1="${b.x.toFixed(1)}" x2="${(b.x + b.width).toFixed(1)}" y1="${(b.y + b.height - 1).toFixed(1)}" y2="${(b.y + b.height - 1).toFixed(1)}" stroke="${col}" stroke-width="1.5" stroke-dasharray="1.5 2.5" stroke-linecap="round" opacity="0.8" pointer-events="none"/>`); } catch {} });
  // The stretch bubble's words get the same dotted underline as everything else you can tap (William), measured per line.
  svg.querySelectorAll("#stretchTip tspan").forEach(t => { try { const L = t.getComputedTextLength(), cx = +t.closest("text").getAttribute("x"), y = +t.getAttribute("y") + 2;
    t.closest("g").insertAdjacentHTML("beforeend", `<line x1="${(cx - L / 2).toFixed(1)}" x2="${(cx + L / 2).toFixed(1)}" y1="${y.toFixed(1)}" y2="${y.toFixed(1)}" stroke="#fff" stroke-width="1" stroke-dasharray="1 1.8" stroke-linecap="round" opacity="0.9" pointer-events="none"/>`); } catch {} });
  if (G.drift) G.drift.el = svg.querySelector("#arrows");
  if (G.boat) { G.boat.el = svg.querySelector("#boat"); boatStep(0); }
  if (G.sw) { G.sw.el = svg.querySelector("#swellBands"); G.sw.surf = svg.querySelector("#surf"); G.sw.lace = svg.querySelector("#wwLaceP"); G.sw.edgeEl = svg.querySelector("#wwEdgeP"); }
  if (G.ww) { G.ww.el = svg.querySelector("#wwFieldR"); G.ww.bands = [...svg.querySelectorAll("#wwShore .wwb")]; }
  Object.assign(G, { layer: svg.querySelector("#gulls"), w, h, top, shore, band: [top + 6, Math.max(top + 20, midY - R - 6)], k: hr?.k ?? 6, ang: ang ?? Math.PI, gs: ph * 0.34 / 14.5 * 0.8,   // gull size in scale with you: about 0.6m long to your 1.8m
    spot: EYES ? [w * 0.8, yAt(w * 0.8) + 14] : [w / 2 + 12, yAt(w / 2 + 12) + 14] });   // eye view: the beach gull stands off to the right, clear of the compass
  if (SEAL) { const xa = Math.max(M + 24, cx - R * 0.6), xb = Math.max(xa + 40, Math.min(w * 0.5, cx + R * 1.4)), gapS = shore - (midY + R), ya = midY + R + Math.max(26, gapS * 0.45), yb = Math.max(ya + 2, shore - Math.max(18, gapS * 0.25));   // clear of the Wind badge (William), short of the surf
    G.seal = { el: svg.querySelector("#seal"), xa, xb, ya, yb, s: ph * 0.0106, t: G.seal?.t ?? 0, x: G.seal?.x, y: G.seal?.y, dir: -1 }; sealStep(0); }
  Y.el = svg.querySelector("#you"); Y.sh = svg.querySelector("#youShadow"); youDraw(G.tt ?? 0);
  gullsReset();
  svg.setAttribute("aria-label", "Sea at " + BEACH.place + ": " + (sea ? sea[1] : "no forecast") + ".");

  // The Streams strip across the top, and the Tide box filling the left half of the beach.
  const ss = $("streamStrip"); ss.hidden = !BEACH.streams; ss.innerHTML = streamHTML(st, T);
  Object.assign(ss.style, { left: M + "px", right: M + "px", top: M + "px", height: topH + "px", fontSize: FS + "px" });
  const rs = $("ripStrip"); rs.hidden = !rip;
  if (rip) { rs.innerHTML = `<b>Rip currents</b> <span>${rip} with this swell</span>`; Object.assign(rs.style, { left: M + "px", right: M + "px", top: ripTop + "px", height: ripH + "px", fontSize: FS + "px" }); }
  // Portland Race (tide race beaches): its state under the Streams strip, coloured from pale (likely calmest) to dark red (very rough).
  const rcs = $("raceStrip"); rcs.hidden = !race;
  if (race) { const why = race.lv === 0 ? "near slack" : race.wind && race.swell ? "wind and swell against stream" : race.wind ? "wind over tide" : race.swell ? "swell against stream" : race.big ? "big sea" : `stream ${stageWord(race.st, T)}`;
    rcs.innerHTML = `<b>${esc(BEACH.race)}</b> <span>${RACE_WORDS[race.lv]} · ${why}</span>`;
    Object.assign(rcs.style, { left: M + "px", right: M + "px", top: ripTop + "px", height: ripH + "px", fontSize: FS + "px", background: RACE_BG[race.lv], color: race.lv >= 2 ? "#FFFFFF" : C.ink }); }
  const tb = $("tideStrip"), tTop = Math.round(Math.max(...curve.filter(([x]) => x < w / 2).map(p => p[1])) + 12);
  tb.innerHTML = tideHTML(td, T); tb.classList.toggle("wide", EYES);
  if (EYES) {   // eye view: one line across the bottom, the same height and margins as the Streams strip, so the two mirror each other
    const th = topH || stripH; let f = FS;
    Object.assign(tb.style, { left: M + "px", width: (w - 2 * M) + "px", height: th + "px", top: (h - M - th) + "px", fontSize: f + "px" });
    while (tb.scrollWidth > tb.clientWidth + 1 && f > 11) { f -= 0.5; tb.style.fontSize = f + "px"; }
    $("shareBtn").style.bottom = (M + th + 6 + Math.round(Math.max(30, th * 0.78)) + 8) + "px";   // above the compass strip
  } else {
  Object.assign(tb.style, { left: M + "px", width: Math.round(w / 2 - M - 6) + "px", height: "auto", fontSize: FS + "px" });
  tb.style.top = Math.round(Math.max(tTop, h - M - tb.offsetHeight)) + "px";   // fits its lines; as far from the bottom as the Streams box is from the top
  $("shareBtn").style.bottom = ""; }
  $("soundBtn").style.bottom = $("shareBtn").style.bottom;
  sndSet(hr);   // the wind and sea sounds follow the time being shown
  Object.assign($("windHit").style, { left: cx - R - 6 + "px", top: midY - R - 6 + "px", width: 2 * R + 12 + "px", height: 2 * R + 12 + "px" });
  Object.assign($("swellHit").style, { left: sx0 + "px", top: sy + "px", width: sw + "px", height: sh + "px" });
}

// ---------- You, stretching before a swim ----------
// A slow loop with pauses: arms up overhead, lean left and right, then each arm pulled across the chest, then rest.
// The shadow is drawn from the same pose, so it stretches too. Angles in degrees: arm 0 = hanging down, 180 = straight up.
const Y = {};
const POSES = [[0, 8, 8, 0], [3, 8, 8, 0], [4.6, 124, 124, 0], [6, 124, 124, 0], [7.6, 118, 130, -11], [9.2, 130, 118, 11], [10.6, 124, 124, 0], [12, 8, 8, 0],
  [13, 8, 8, 0], [14.6, -88, 8, 0], [16, -88, 8, 0], [17.4, 8, 8, 0], [19, 8, -88, 0], [20.4, 8, -88, 0], [21.8, 8, 8, 0], [24, 8, 8, 0]];   // [seconds, right arm, left arm, lean]; -88 = pulled across the chest
const poseAt = t => { const T = POSES[POSES.length - 1][0]; t = ((t % T) + T) % T; let i = 0; while (POSES[i + 1][0] <= t) i++;
  const a = POSES[i], b = POSES[i + 1], u = (t - a[0]) / (b[0] - a[0]), e = u * u * (3 - 2 * u); return [1, 2, 3].map(k => a[k] + (b[k] - a[k]) * e); };
// Each arm is one smooth curve from the shoulder, bending gently at the elbow, ending in a hand.
const arm = (x, y, deg, side) => { const r = deg * Math.PI / 180, r2 = r - 0.06 + 1.5 * ((1 - Math.cos(r)) / 2) ** 2;   // forearm bends in a little
  const ex = x + side * 47 * Math.sin(r), ey = y + 47 * Math.cos(r), hx = ex + side * 42 * Math.sin(r2), hy = ey + 42 * Math.cos(r2);
  const cx = ex + (ex - (x + hx) / 2) * 0.4, cy = ey + (ey - (y + hy) / 2) * 0.4;   // a soft bend at the elbow
  // Where the arm leaves the body: a smooth web from the shoulder along the underside of the upper arm down into the
  // side of the body, so a raised arm flows into the torso instead of meeting it at a hard corner.
  const ux = x + side * 26 * Math.sin(r) - side * 5.5 * Math.cos(r), uy = y + 26 * Math.cos(r) + 5.5 * Math.sin(r), px = x - side * 3, py = y + 30;
  const web = `M${x + side * 2} ${y - 2}L${ux.toFixed(1)} ${uy.toFixed(1)}Q${(x - side * 1).toFixed(1)} ${(y + 12).toFixed(1)} ${px} ${py}L${x - side * 8} ${y + 6}Z`;
  const hand = `<ellipse cx="0" cy="0" rx="8" ry="10.5" transform="translate(${(hx + side * 6 * Math.sin(r2)).toFixed(1)} ${(hy + 6 * Math.cos(r2)).toFixed(1)}) rotate(${(-side * r2 * 180 / Math.PI).toFixed(0)})"/>`;
  return { d: `M${x} ${y}Q${cx.toFixed(1)} ${cy.toFixed(1)} ${hx.toFixed(1)} ${hy.toFixed(1)}`, web, hand }; };
function youFig(t) {
  const [ra, la, lean0] = poseAt(t), A = [arm(76, 60, ra, 1), arm(24, 60, la, -1)];
  // Watching (BEACH.pose "watch", William): a telescope on a tripod beside you, pointing out to sea; you lean in to the eyepiece
  // with one hand on it, and it slowly sweeps from side to side.
  const watch = BEACH.pose === "watch", sweep = Math.sin(2 * Math.PI * t / 16), lean = watch ? -7 + 1.2 * sweep : lean0;
  const scope = !watch ? "" : (() => { const hx = 4, hy = 8, r = (-62 + 6 * sweep) * Math.PI / 180, ux = Math.sin(r), uy = -Math.cos(r);
    const P = (k, w) => [hx + ux * k - uy * w, hy + uy * k + ux * w].map(v => v.toFixed(1)).join(" ");
    return `<path d="M${hx} ${hy}L-34 236M${hx} ${hy}L-4 238M${hx} ${hy}L20 234" stroke="${C.ink}" stroke-width="4" stroke-linecap="round"/>` +
      `<path d="M${hx - 5} ${hy + 30}L${hx + 5} ${hy + 30}" stroke="${C.ink}" stroke-width="3"/><circle cx="${hx}" cy="${hy}" r="5"/>` +
      `<path d="M${P(-24, 4)}L${P(42, 8)}L${P(42, -8)}L${P(-24, -4)}Z"/><path d="M${P(38, 10)}L${P(50, 10)}L${P(50, -10)}L${P(38, -10)}Z"/>` +
      `<path d="M${P(-24, 3)}L${P(-34, 3)}L${P(-34, -3)}L${P(-24, -3)}Z"/>`; })();
  const arms = watch ? [arm(76, 60, 8, 1), arm(24, 60, 30, -1)].map(a => `<path d="${a.d}" fill="none" stroke="${C.ink}" stroke-width="12.5" stroke-linecap="round"/><path d="${a.web}"/>${a.hand}`).join("")
    : A.map(a => `<path d="${a.d}" fill="none" stroke="${C.ink}" stroke-width="12.5" stroke-linecap="round"/><path d="${a.web}"/>${a.hand}`).join("");
  // Rounded shoulders cover where the arms join; a pelvis bridges the legs and the leaning body so the hips stay smooth.
  const joints = `<circle cx="74" cy="62" r="9"/><circle cx="26" cy="62" r="9"/>`;
  const feet = `<ellipse cx="63" cy="235" rx="9" ry="5"/><ellipse cx="37" cy="235" rx="9" ry="5"/>`;   // heels, seen from behind
  return `<g transform="translate(${Y.ox.toFixed(1)} ${(-Y.ph + 5 * Y.sc).toFixed(1)}) scale(${Y.sx.toFixed(4)} ${Y.sc.toFixed(4)})">${scope}<path d="${LEGS}"/>${feet}<ellipse cx="50" cy="134" rx="23" ry="11"/><g transform="rotate(${lean.toFixed(1)} 50 136)"><path d="${TORSO}"/><ellipse cx="50" cy="23" rx="12.5" ry="16.5"/>${arms}${joints}</g></g>`;
}
// ---------- You, version 2 (?look=new while William compares) ----------
// Built like a real body seen from behind: every limb is a chain of rounded, tapering segments (shoulder, upper arm,
// elbow, forearm, wrist, hand; hip, thigh, knee, calf, ankle, heel) all in one navy, so the joints run smoothly into
// each other and into the torso. Arms are placed by where the hand should be; the elbow bends the natural way.
const LOOK = new URLSearchParams(location.search).get("look") !== "old";   // William, 19 Dec: new look is better (?look=old shows the previous drawings)
const f1_ = v => v.toFixed(1);
// A tapering segment between two round ends (the outline of two circles and the lines touching both).
const seg = (ax, ay, ra, bx, by, rb) => { const dx = bx - ax, dy = by - ay, d = Math.hypot(dx, dy) || 0.01, t = Math.atan2(dy, dx), p = Math.acos(Math.max(-1, Math.min(1, (ra - rb) / d)));
  const P = (x, y, r, a) => f1_(x + r * Math.cos(a)) + " " + f1_(y + r * Math.sin(a));
  return `M${P(ax, ay, ra, t + p)}L${P(bx, by, rb, t + p)}A${f1_(rb)} ${f1_(rb)} 0 0 0 ${P(bx, by, rb, t - p)}L${P(ax, ay, ra, t - p)}A${f1_(ra)} ${f1_(ra)} 0 1 0 ${P(ax, ay, ra, t + p)}Z`; };
// A chain of points with a radius at each: one smooth limb.
const limb = pts => pts.slice(1).map((b, i) => seg(...pts[i], ...b)).join("");
// Two-bone reach: shoulder (sx, sy) to hand target; the elbow goes to the outer / lower side.
function reach(sx, sy, ang, dist, side, up = 0, hold = null, L1 = 41, L2 = 35) {
  const a = ang * Math.PI / 180; let tx = sx + side * dist * Math.sin(a), ty = sy + dist * Math.cos(a);
  if (hold) { tx += (hold[0] - tx) * hold[2]; ty += (hold[1] - ty) * hold[2]; }   // reaching for a point (the other elbow)
  const d = Math.max(12, Math.min(L1 + L2 - 0.5, Math.hypot(tx - sx, ty - sy))), k0 = Math.atan2(ty - sy, tx - sx); tx = sx + d * Math.cos(k0); ty = sy + d * Math.sin(k0);
  const base = Math.atan2(ty - sy, tx - sx), k = Math.acos(Math.max(-1, Math.min(1, (L1 * L1 + d * d - L2 * L2) / (2 * L1 * d))));
  const E = [base + k, base - k].map(b => [sx + L1 * Math.cos(b), sy + L1 * Math.sin(b)]);
  const sc = ([x, y]) => (1 - up) * (side * (x - sx) + 0.6 * (y - sy)) - up * 2 * (y - sy),   // up: 1 = elbow pointing up (hand behind the head)
    [ex, ey] = sc(E[0]) >= sc(E[1]) ? E[0] : E[1];
  return { ex, ey, wx: tx, wy: ty }; }
function arm2(sx, sy, ang, dist, side, up, hold) {
  const { ex, ey, wx, wy } = reach(sx, sy, ang, dist, side, up, hold), ux = (wx - ex) / 35, uy = (wy - ey) / 35;
  const mx = sx + (ex - sx) * 0.42, my = sy + (ey - sy) * 0.42, fx = ex + (wx - ex) * 0.3, fy = ey + (wy - ey) * 0.3;
  const hand = limb([[wx, wy, 3.6], [wx + ux * 8, wy + uy * 8, 4.8], [wx + ux * 15, wy + uy * 15, 3.3]]);
  const thumb = seg(wx + ux * 3, wy + uy * 3, 2.2, wx + ux * 9 - uy * side * 3.8, wy + uy * 9 + ux * side * 3.8, 1.6);
  const web = seg(sx - side * 6, sy + 15, 5.5, sx + (ex - sx) * 0.2, sy + (ey - sy) * 0.2, 7.4);   // the side of the back flowing up into the arm
  return web + limb([[sx, sy, 8.4], [mx, my, 7.2], [ex, ey, 5.4], [fx, fy, 5.9], [wx, wy, 3.7]]) + hand + thumb; }
// Back and shoulders: neck into sloping trapezius, round shoulders, the back narrowing to the waist, out to the hips.
const BACK2 = (() => { const R = [[56, 35], [56, 42, 59.5, 46, 66, 49], [71.5, 51.5, 74.5, 54, 74.5, 60], [74.5, 66, 71, 71, 69, 78], [67.5, 91, 64.5, 101, 64.5, 111], [64.5, 119, 68, 126, 68.8, 134], [69.4, 141, 68, 147, 64, 151]];
  const m = p => p.map((v, i) => i % 2 ? v : 100 - v), L = R.slice(1).reverse().map((c, i, a) => { const prev = i + 1 < a.length ? a[i + 1].slice(-2) : R[0]; return [...m(c.slice(2, 4)), ...m(c.slice(0, 2)), ...m(prev)]; });
  return `M${R[0].join(" ")}` + R.slice(1).map(c => "C" + c.join(" ")).join("") + "L50 150L31.5 148" + L.map(c => "C" + c.join(" ")).join("") + "Z"; })();
// Hips and legs: buttocks, thighs tapering to the knee, calves swelling below it, slim ankles, heels seen from behind.
const LEGS2 = (() => { const leg = s => limb([[50 + s * 8.2, 142, 11], [50 + s * 9.8, 164, 9.4], [50 + s * 10.6, 186, 7.3], [50 + s * 10.9, 198, 7.8], [50 + s * 11, 213, 5.5], [50 + s * 11, 229, 4]]) +
  `<ellipse cx="${50 + s * 11.3}" cy="234" rx="5.2" ry="4.2"/><ellipse cx="${50 + s * 13}" cy="236" rx="4.5" ry="2.6"/>`;   // heel, and the toes just showing beyond it
  return [1, -1].map(s => `<path d="${leg(s).replace(/<ellipse.*$/, "")}"/>` + leg(s).match(/<ellipse.*$/)[0]).join("") + `<path d="M39 116C35 121 31.2 129 31.3 138C31.5 147 38 152 50 151C62 152 68.5 147 68.7 138C68.8 129 65 121 61 116Z"/>`; })();
// The stretches, as hand positions from each shoulder: [seconds, right angle, right reach, left angle, left reach, lean,
// right elbow up, left elbow up].
// Angle 0 = hand hanging straight down, 90 = out to the side, 180 = straight up, beyond 180 = across over the head,
// below 0 = in towards the middle of your back. Chosen so each one reads clearly from behind.
const POSES2 = [[0, 6, 76, 6, 76, 0], [3, 6, 76, 6, 76, 0],
  [4.8, 192, 75, 192, 75, 0], [6.6, 192, 75, 192, 75, 0],                       // reach up tall, hands together
  [8.4, 200, 72, 3, 75, -13], [10, 200, 72, 3, 75, -13],                         // right arm over, lean left, left hand slides down the leg
  [11.8, 3, 75, 200, 72, 13], [13.4, 3, 75, 200, 72, 13],                        // and the other side
  [15, 6, 76, 6, 76, 0], [16, 6, 76, 6, 76, 0],
  [17.6, -16, 71, -16, 71, 0], [19.6, -13, 72, -13, 72, 0],                      // hands clasped behind your back, shoulders drawn back
  [21, 6, 76, 6, 76, 0],
  [23, 250, 24, 214, 68, -3, 1], [25, 250, 24, 214, 68, -3, 1],                        // right elbow up, hand behind your head, left hand on the elbow
  [26.6, 120, 70, 120, 70, 0],
  [28.4, 214, 68, 250, 24, 3, 0, 1], [30.4, 214, 68, 250, 24, 3, 0, 1],                      // and the other arm
  [32, 6, 76, 6, 76, 0], [34, 6, 76, 6, 76, 0]];
// (A touch-your-toes fold was tried on 20 Dec and taken out again by William. youFig3 can still draw it: 9th value = fold 0..1.)
const pose2At = t => { const T = POSES2[POSES2.length - 1][0]; t = ((t % T) + T) % T; let i = 0; while (POSES2[i + 1][0] <= t) i++;
  const a = POSES2[i], b = POSES2[i + 1], u = (t - a[0]) / (b[0] - a[0]), e = u * u * (3 - 2 * u);
  return [1, 2, 3, 4, 5, 6, 7, 8].map(k => (a[k] ?? 0) + ((b[k] ?? 0) - (a[k] ?? 0)) * e); };
function youFig2(t) {
  const watch = BEACH.pose === "watch", sweep = Math.sin(2 * Math.PI * t / 16);
  let [ra, rd, la, ld, lean, ru, lu] = pose2At(t);
  if (watch) { [ra, rd, la, ld, lean, ru, lu] = [8, 72, 150, 50, -7 + 1.2 * sweep, 0, 0]; }
  // With one elbow up behind the head, the other hand holds that elbow.
  const eR = reach(74, 58, ra, rd, 1, ru), eL = reach(26, 58, la, ld, -1, lu);
  const R = arm2(74, 58, ra, rd, 1, ru, lu > 0 ? [eL.ex - 4, eL.ey - 1, lu] : null), L = arm2(26, 58, la, ld, -1, lu, ru > 0 ? [eR.ex + 4, eR.ey - 1, ru] : null);
  const scope = !watch ? "" : (() => { const hx = 4, hy = 8, r = (-62 + 6 * sweep) * Math.PI / 180, ux = Math.sin(r), uy = -Math.cos(r);
    const P = (k, w) => [hx + ux * k - uy * w, hy + uy * k + ux * w].map(v => v.toFixed(1)).join(" ");
    return `<path d="M${hx} ${hy}L-34 236M${hx} ${hy}L-4 238M${hx} ${hy}L20 234" stroke="${C.ink}" stroke-width="4" stroke-linecap="round"/>` +
      `<path d="M${hx - 5} ${hy + 30}L${hx + 5} ${hy + 30}" stroke="${C.ink}" stroke-width="3"/><circle cx="${hx}" cy="${hy}" r="5"/>` +
      `<path d="M${P(-24, 4)}L${P(42, 8)}L${P(42, -8)}L${P(-24, -4)}Z"/><path d="M${P(38, 10)}L${P(50, 10)}L${P(50, -10)}L${P(38, -10)}Z"/>` +
      `<path d="M${P(-24, 3)}L${P(-34, 3)}L${P(-34, -3)}L${P(-24, -3)}Z"/>`; })();
  const head = `<ellipse cx="50" cy="22" rx="12.6" ry="15.6"/><path d="M44 30L56 30L57 44L43 44Z"/><ellipse cx="38.2" cy="25" rx="1.8" ry="3.6"/><ellipse cx="61.8" cy="25" rx="1.8" ry="3.6"/>`;
  return `<g transform="translate(${Y.ox.toFixed(1)} ${(-Y.ph + 5 * Y.sc).toFixed(1)}) scale(${Y.sx.toFixed(4)} ${Y.sc.toFixed(4)})">${scope}${LEGS2}<g transform="rotate(${lean.toFixed(1)} 50 138)"><path d="${BACK2}"/>${head}<path d="${R}${L}"/></g></g>`;
}
// ---------- You, version 3: a real human outline (William, 19 Dec: "must look like the silhouette of a real human") ----------
// Proportions of an adult seen from behind, about 7.5 heads tall (1 unit ≈ 7.5mm): shoulders about 61 wide, waist 40,
// hips 47, legs touching at the top of the thighs, knees, calves and ankles shaped as they are. The outline is a smooth
// curve through measured points. Arms and legs are drawn as smooth tapering shapes swept along a curved bone line,
// so the shoulder, elbow and wrist bend without any visible joins.
const smoothPath = (P, closed = true) => {   // Catmull-Rom curve through the points, as SVG cubic curves
  const n = P.length, g = i => P[closed ? (i + n) % n : Math.max(0, Math.min(n - 1, i))]; let d = `M${f1_(P[0][0])} ${f1_(P[0][1])}`;
  for (let i = 0; i < (closed ? n : n - 1); i++) { const p0 = g(i - 1), p1 = g(i), p2 = g(i + 1), p3 = g(i + 2);
    d += `C${f1_(p1[0] + (p2[0] - p0[0]) / 6)} ${f1_(p1[1] + (p2[1] - p0[1]) / 6)} ${f1_(p2[0] - (p3[0] - p1[0]) / 6)} ${f1_(p2[1] - (p3[1] - p1[1]) / 6)} ${f1_(p2[0])} ${f1_(p2[1])}`; }
  return d + (closed ? "Z" : ""); };
const mirrorHalf = R => [...R, ...R.slice(0, -1).reverse().slice(0, -1).map(([x, y]) => [100 - x, y])];
// Head, neck and back down to the waist (the part that leans in a side bend), right half from the crown.
const UPPER3 = smoothPath(mirrorHalf([[50, 5.6], [55.2, 6.4], [59.4, 9.3], [61.9, 14], [62.7, 20], [62.1, 25.6], [62.9, 27.6], [62.8, 31.4], [61.1, 34.4], [59, 37.6], [57.5, 41],
  [57.6, 44.5], [61, 48.6], [67, 51.4], [72, 53.6], [75, 56.5], [76.2, 61], [75.6, 67], [74.4, 73], [73.6, 81], [72, 90], [70.4, 98], [70, 106], [67.5, 113], [60, 117.5], [50, 118.5]]));
// Hips and legs, right half: waist, hips, outer thigh, knee, calf, ankle, heel, then up the inside of the leg.
const LOWER3_PTS = [[50, 100], [64, 100.5], [70.3, 106], [72.4, 114], [73.4, 123], [73.2, 133], [72.2, 144], [70.6, 156], [68.8, 166], [67.8, 174],
  [68.6, 182], [69.4, 190], [68.6, 200], [66.4, 212], [64.2, 222], [63.4, 229], [64.4, 234], [63.6, 237.6], [60.2, 238.6], [57, 237.8], [56.2, 233.5], [56.4, 227],
  [55.6, 219], [54.2, 208], [53.6, 197], [54.2, 186], [55, 178], [54.6, 170], [53, 160], [51.4, 148], [50.6, 140], [50, 136]], LOWER3 = smoothPath(mirrorHalf(LOWER3_PTS));
// Feet apart (w 0..1): each leg swings out from the hip.
const lowerWide = w => smoothPath(mirrorHalf(LOWER3_PTS.map(([x, y]) => [x + w * 9 * Math.max(0, y - 122) / 116, y])));
// A smooth limb: a bone line through the given points, with the width (each side) given at fractions of its length.
function sweep(pts, prof, N = 28) {
  const seg = [], L = []; let tot = 0;
  for (let i = 0; i < pts.length - 1; i++) { const l = Math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]); L.push(l); tot += l; }
  const cr = (i, u) => { const g = k => pts[Math.max(0, Math.min(pts.length - 1, k))], p0 = g(i - 1), p1 = g(i), p2 = g(i + 1), p3 = g(i + 2), u2 = u * u, u3 = u2 * u;
    return [0, 1].map(c => 0.5 * (2 * p1[c] + (-p0[c] + p2[c]) * u + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * u2 + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * u3)); };
  const at = s => { let i = 0, acc = 0; while (i < L.length - 1 && acc + L[i] < s) acc += L[i++]; return cr(i, Math.min(1, (s - acc) / L[i])); };
  // Each profile entry is [fraction, width on one side, width on the other side (if different)].
  // Widths follow a smooth curve through the profile (no flat spots or kinks between the measured points).
  const wid = (t, c = 1) => { const n = prof.length, W = k => { const q = prof[Math.max(0, Math.min(n - 1, k))]; return q[c] ?? q[1]; }, T = k => prof[Math.max(0, Math.min(n - 1, k))][0];
    let i = 0; while (i < n - 2 && prof[i + 1][0] < t) i++; const h = T(i + 1) - T(i), u = Math.max(0, Math.min(1, (t - T(i)) / h));
    const m0 = (W(i + 1) - W(i - 1)) / ((T(i + 1) - T(i - 1)) || h) * h, m1 = (W(i + 2) - W(i)) / ((T(i + 2) - T(i)) || h) * h, u2 = u * u, u3 = u2 * u;
    return (2 * u3 - 3 * u2 + 1) * W(i) + (u3 - 2 * u2 + u) * m0 + (-2 * u3 + 3 * u2) * W(i + 1) + (u3 - u2) * m1; };
  const A = [], B = [];
  for (let k = 0; k <= N; k++) { const t = k / N, p = at(t * tot), q = at(Math.min(tot, t * tot + 0.5)), r = at(Math.max(0, t * tot - 0.5));
    let tx = q[0] - r[0], ty = q[1] - r[1]; const tl = Math.hypot(tx, ty) || 1; tx /= tl; ty /= tl; const wa = wid(t, 1), wb = wid(t, 2);
    A.push([p[0] - ty * wa, p[1] + tx * wa]); B.push([p[0] + ty * wb, p[1] - tx * wb]); }
  // Round off any corner the bend of a joint leaves in either edge (three passes of corner cutting, ends kept).
  const soft = P => { for (let r = 0; r < 3; r++) { const Q = [P[0]]; for (let i = 0; i < P.length - 1; i++) { const [a, b] = [P[i], P[i + 1]];
    Q.push([0.75 * a[0] + 0.25 * b[0], 0.75 * a[1] + 0.25 * b[1]], [0.25 * a[0] + 0.75 * b[0], 0.25 * a[1] + 0.75 * b[1]]); } Q.push(P[P.length - 1]); P = Q; } return P; };
  const As = soft(A), Bs = soft(B); A.length = 0; A.push(...As); B.length = 0; B.push(...Bs);
  sweep.A = A; sweep.B = B;   // the two edges, for joining the arm to the body
  // Rounded ends, easing from one side's width to the other's so there's no step where they meet.
  const end = (c, w0, w1, a0) => Array.from({ length: 11 }, (_, j) => { const u = j / 10, a = a0 - Math.PI * u, w = w0 + (w1 - w0) * (1 - Math.cos(Math.PI * u)) / 2; return [c[0] + w * Math.cos(a), c[1] + w * Math.sin(a)]; });
  const p0 = at(0), p1 = at(tot), d0 = Math.atan2(at(0.5)[1] - p0[1], at(0.5)[0] - p0[0]), d1 = Math.atan2(p1[1] - at(tot - 0.5)[1], p1[0] - at(tot - 0.5)[0]);
  return [...A, ...end(p1, wid(1, 1), wid(1, 2), d1 + Math.PI / 2).slice(1, -1), ...[...B].reverse(), ...end(p0, wid(0, 2), wid(0, 1), d0 - Math.PI / 2).slice(1, -1)]; }
const polyD = P => "M" + P.map(([x, y]) => f1_(x) + " " + f1_(y)).join("L") + "Z";
// One arm: shoulder joint, elbow (two-bone reach, as before), wrist, then the hand carrying on the line of the forearm with a
// slight curl. Widths from a real arm seen from behind, different on each side: the round deltoid cap on the outside, the
// triceps, a slim bony elbow, the forearm muscles swelling just below it (more on the thumb side), a slim wrist, the hand.
const ARM_W = [[0, 5.2, 5.6], [0.07, 6.9, 8.6], [0.2, 6.6, 7.9], [0.32, 6.1, 6.6], [0.44, 5.1, 5.4], [0.52, 5.4, 5.8], [0.62, 4.8, 5.1],
  [0.74, 3.9, 4], [0.79, 3.7, 3.8], [0.86, 4.1, 4.3], [0.94, 3.9, 3.8], [1, 2.6]];
function arm3(sx, sy, ang, dist, side, up, hold, ls = 1) {
  const { ex, ey, wx, wy } = reach(sx, sy, ang, dist, side, up, hold, 44 * ls, 34 * ls);
  const fx = (wx - ex) / (34 * ls), fy = (wy - ey) / (34 * ls), cx = -fy * side, cy = fx * side;   // forearm direction; curl towards the body's middle
  const h1 = [wx + fx * 10 + cx * 0.6, wy + fy * 10 + cy * 0.6], h2 = [wx + fx * 19 + cx * 1.8, wy + fy * 19 + cy * 1.8];
  const ux = ex - sx, uy = ey - sy;
  const armPts = [[sx, sy], [sx + ux * 0.5, sy + uy * 0.5], [ex, ey], [ex + (wx - ex) * 0.5, ey + (wy - ey) * 0.5], [wx, wy], h1, h2];
  const prof = side > 0 ? ARM_W : ARM_W.map(([t, a, b]) => [t, b ?? a, a]);   // [inner, outer] put on the right edges for each arm
  const P = sweep(armPts, prof, 60), inner = (side > 0 ? sweep.A : sweep.B).slice(), outer = (side > 0 ? sweep.B : sweep.A).slice(), N = inner.length - 1;
  // C: the top of the rounded shoulder, so the line from the neck runs smoothly over it onto the arm.
  const ul = Math.hypot(ux, uy) || 1, ox = side * uy / ul, oy = -side * ux / ul;   // ox, oy: towards the outside of the upper arm
  const C = [sx + (ox * 0.8 - ux / ul * 0.55) * 8, sy + (oy * 0.8 - uy / ul * 0.55) * 8];
  // K: just outside the round end of the arm at the shoulder, so the side of the back passes outside it rather than leaving it
  // hanging below a raised arm.
  const K = [sx + side * 8.2, sy + 7.5];
  return { svg: `<path d="${polyD(P)}"/>`, C, K, S: [sx, sy], O: lerp2(outer[Math.round(N * 0.1)], inner[Math.round(N * 0.1)], 0.1), U: inner[Math.round(N * 0.27)], under: inner.slice(Math.round(N * 0.03), Math.round(N * 0.42)), up: (() => { const a = Math.acos(Math.max(-1, Math.min(1, uy / Math.hypot(ux, uy)))) * 180 / Math.PI, u = Math.max(0, Math.min(1, (a - 40) / 80)); return u * u * (3 - 2 * u); })() }; }
// Head, neck and back to the waist, drawn each frame: raising an arm lifts that shoulder and bunches the muscle beside the
// neck, and the side of the back sweeps up into the underside of the arm, the way a real body does (no ball joints).
const HEAD3 = [[50, 5.6], [55.2, 6.4], [59.4, 9.3], [61.9, 14], [62.7, 20], [62.6, 26], [62.2, 31], [60.8, 35], [58.9, 38.6], [58.1, 42.2]];
const WAIST3 = [[73.6, 81], [72, 90], [70.4, 98], [70.1, 106], [69.6, 113], [63, 119.5]];
const lerp2 = (a, b, e) => [a[0] + (b[0] - a[0]) * e, a[1] + (b[1] - a[1]) * e];
function upper3(R, L, eR, eL) {
  const half = (A, e, s) => { const m = ([x, y]) => [s > 0 ? x : 100 - x, y];
    // The side under the arm: by your side, the back's own outline; as the arm rises, a straight run from the underside of the
    // arm down to the waist (no shoulder knob left showing below it).
    const side = [[74.8, 71], [74.2, 76.5]].map((p, k) => lerp2(m(p), m([[76.9, 66], [75.4, 74]][k]), A.up));
    const under = A.up > 0.05 ? [A.under[Math.round(A.under.length * 0.2)]] : [];
    return [...HEAD3.map(m), m([60.8 - 0.6 * e, 46.6 - 2.2 * e]), m([66.4 - 1.2 * e, 50.2 - 4.6 * e]), lerp2(A.C, A.O, e), A.O, ...under, ...side, ...WAIST3.map(m)]; };
  // The armpit: the point on the underside of the arm nearest where the side of the back would be, so the back always
  // runs smoothly into the arm and never bulges out beside it (William, 20 Dec: a block stuck out under raised arms).
  const pitI = (A, m) => { const q = m([74.6, 72]); let k = 0; A.under.forEach((p, i) => { if (Math.hypot(p[0] - q[0], p[1] - q[1]) < Math.hypot(A.under[k][0] - q[0], A.under[k][1] - q[1])) k = i; }); return k; };
  const pit = (A, m) => A.under[pitI(A, m)];
  // ...and a point a little further along the arm first, so the line leaves the arm along it, not across it.
  const pitUp = (A, m) => A.under[Math.min(A.under.length - 1, pitI(A, m) + 8)];
  const r = half(R, eR, 1), l = half(L, eL, -1);
  return smoothPath([...r, [50, 121], ...l.reverse()].filter((p, i, a) => !(p[0] === 50 && i === a.length - 1))); }
const lift = a => { const u = Math.max(0, Math.min(1, (a - 50) / 100)); return u * u * (3 - 2 * u); };   // how far a shoulder rises, by how high the hand is
// Eye view (William, 21 Dec): no person anywhere. The scene is what you see from your own eyes standing on the beach:
// the Tide strip runs along the bottom like the Streams strip at the top, with a flat compass strip above it.
// (The old person code is kept but never drawn.)
// Round Swell badge with a direction arrow (William, 21 Dec): LIVE since v=151; ?swell2=0 shows the old box (remembered per phone), ?swell2=1 returns.
const SW2 = (() => { const q = new URLSearchParams(location.search).get("swell2"); try { if (q === "0") localStorage.setItem("tc-swell2", "0"); if (q === "1") localStorage.removeItem("tc-swell2"); return localStorage.getItem("tc-swell2") !== "0"; } catch { return q !== "0"; } })();
// Sound (wind + sea) is OFF for now (William, 21 Dec: the speaker button distracts from Share); ?sound=1 brings the button back for testing.
const SOUND = new URLSearchParams(location.search).get("sound") === "1";
// Swell icon on the map (William, 21 Dec): LIVE since v=154; ?mapswell=0 hides (remembered per phone), ?mapswell=1 returns.
const MAP_SW = (() => { const q = new URLSearchParams(location.search).get("mapswell"); try { if (q === "0") localStorage.setItem("tc-mapsw", "0"); if (q === "1") localStorage.removeItem("tc-mapsw"); return localStorage.getItem("tc-mapsw") !== "0"; } catch { return q !== "0"; } })();
const EYES = true;
try { localStorage.removeItem("tc-person"); localStorage.removeItem("tc-eyes"); } catch {}
const STRETCH_TIP = new URLSearchParams(location.search).get("stretch") !== "0";   // live for all (William, 20 Dec); ?stretch=0 hides it
function youFig3(t) {
  const watch = BEACH.pose === "watch", sweep16 = Math.sin(2 * Math.PI * t / 16);
  let [ra, rd, la, ld, lean, ru, lu, fold] = pose2At(t);
  if (watch) { [ra, rd, la, ld, lean, ru, lu, fold] = [6, 80, 150, 52, -7 + 1.2 * sweep16, 0, 0, 0]; }
  else { rd *= 80 / 76; ld *= 80 / 76; if (ra < 7) ra -= 3.5 * (1 - Math.max(0, ra) / 7); if (la < 7) la -= 3.5 * (1 - Math.max(0, la) / 7); }   // relaxed arms hang close to your sides
  const eR = lift(ra), eL = lift(la), sR = [72.6 - 1.6 * eR, 59 - 6.5 * eR], sL = [27.4 + 1.6 * eL, 59 - 6.5 * eL];
  const kR = reach(...sR, ra, rd, 1, ru, null, 44, 34), kL = reach(...sL, la, ld, -1, lu, null, 44, 34);
  const R = arm3(...sR, ra, rd, 1, ru, lu > 0 ? [kL.ex - 4, kL.ey - 1, lu] : null), L = arm3(...sL, la, ld, -1, lu, ru > 0 ? [kR.ex + 4, kR.ey - 1, ru] : null);
  const scope = !watch ? "" : (() => { const hx = 4, hy = 8, r = (-62 + 6 * sweep16) * Math.PI / 180, ux = Math.sin(r), uy = -Math.cos(r);
    const P = (k, w) => [hx + ux * k - uy * w, hy + uy * k + ux * w].map(v => v.toFixed(1)).join(" ");
    return `<path d="M${hx} ${hy}L-34 236M${hx} ${hy}L-4 238M${hx} ${hy}L20 234" stroke="${C.ink}" stroke-width="4" stroke-linecap="round"/>` +
      `<path d="M${hx - 5} ${hy + 30}L${hx + 5} ${hy + 30}" stroke="${C.ink}" stroke-width="3"/><circle cx="${hx}" cy="${hy}" r="5"/>` +
      `<path d="M${P(-24, 4)}L${P(42, 8)}L${P(42, -8)}L${P(-24, -4)}Z"/><path d="M${P(38, 10)}L${P(50, 10)}L${P(50, -10)}L${P(38, -10)}Z"/>` +
      `<path d="M${P(-24, 3)}L${P(-34, 3)}L${P(-34, -3)}L${P(-24, -3)}Z"/>`; })();
  const box = `translate(${Y.ox.toFixed(1)} ${(-Y.ph + 5 * Y.sc).toFixed(1)}) scale(${Y.sx.toFixed(4)} ${Y.sc.toFixed(4)})`;
  if (fold > 0.001) {
    // Touching your toes, seen from behind and a little above: the upper body tips forward from the hips, away from us, so
    // the back looks shorter and shorter (it ends as a rounded hump above the hips, with the head tucked down), and it goes
    // behind your hips. The arms hang straight down past your legs to your toes.
    const P = 126, th = fold * 105 * Math.PI / 180, el = 25 * Math.PI / 180, k = Math.cos(th - el) / Math.cos(el), Y2 = y => P + (y - P) * k;
    const ls = 1 + 0.25 * fold * fold, toe = s => [50 + s * (21 + 8 * fold), 222], legs = lowerWide(fold);
    // The head hangs upside down between the knees, seen through the gap between the legs.
    const head = fold > 0.75 ? `<ellipse cx="50" cy="${(186 - 8 * (1 - fold)).toFixed(1)}" rx="${(10.5 * Math.min(1, (fold - 0.75) * 4)).toFixed(1)}" ry="${(12.5 * Math.min(1, (fold - 0.75) * 4)).toFixed(1)}"/>` : "";
    const Rf = arm3(sR[0], Y2(sR[1]), ra, rd, 1, 0, [...toe(1), fold], ls), Lf = arm3(sL[0], Y2(sL[1]), la, ld, -1, 0, [...toe(-1), fold], ls);
    const upper = `<g transform="matrix(1 0 0 ${k.toFixed(3)} 0 ${(P * (1 - k)).toFixed(2)})"><path d="${upper3(R, L, eR, eL)}"/></g>`;
    return fold > 0.35 ? `<g transform="${box}">${head}${upper}${Rf.svg}${Lf.svg}<path d="${legs}"/></g>`
      : `<g transform="${box}"><path d="${legs}"/>${upper}${Rf.svg}${Lf.svg}</g>`; }
  return `<g transform="${box}">${scope}<path d="${LOWER3}"/><g transform="rotate(${lean.toFixed(1)} 50 112)"><path d="${upper3(R, L, eR, eL)}"/>${R.svg}${L.svg}</g></g>`;
}
function youDraw(t) { if (!Y.el) return; const f = (LOOK ? youFig3 : youFig)(t); Y.el.innerHTML = f; Y.sh.innerHTML = f.replaceAll(`stroke="${C.ink}"`, `stroke="#9C7A45"`); }

// ---------- Sound (William, 21 Dec): wind and sea, both following the forecast ----------
// Two sounds made on the phone (no recordings, so nothing to license): the wind, silent in a calm and a roaring,
// whistling gale at 50 knots, rising and falling with the gusts; and the sea, from a gentle lap at the waterline to
// heavy breaking waves, one wave every swell period. Off until you tap the speaker button (phones only allow sound
// after a tap); it pauses when the app is hidden. On iPhone the ring/silent switch mutes it.
const SND = { on: false, ctx: null, k: 0, g: 0, x: 0, p: 8, next: 0, gustAt: 0 };
function sndNoise(ctx, brown) { const n = ctx.sampleRate * 4, b = ctx.createBuffer(1, n, ctx.sampleRate), d = b.getChannelData(0); let last = 0;
  for (let i = 0; i < n; i++) { const w = Math.random() * 2 - 1; if (brown) { last = (last + 0.02 * w) / 1.02; d[i] = last * 3.5; } else d[i] = w; }
  return b; }
function sndLoop(ctx, buf) { const s = ctx.createBufferSource(); s.buffer = buf; s.loop = true; s.loopStart = Math.random(); s.start(); return s; }
function sndStart() {
  const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return false;
  const ctx = SND.ctx = new AC(), out = ctx.createGain(), lim = ctx.createDynamicsCompressor(); out.gain.value = 0.9; SND.out = out;
  lim.threshold.value = -10; lim.knee.value = 8; lim.ratio.value = 12; lim.attack.value = 0.005; lim.release.value = 0.25; out.connect(lim); lim.connect(ctx.destination);   // keeps a full gale and big surf from distorting
  SND.white = sndNoise(ctx, false); SND.brown = sndNoise(ctx, true);
  // Wind: broad noise through a band-pass (brighter as it blows harder), plus a narrow whistle that comes in above ~22 knots.
  const wbp = SND.wbp = ctx.createBiquadFilter(); wbp.type = "bandpass"; wbp.Q.value = 0.7; wbp.frequency.value = 300;
  const wg = SND.wg = ctx.createGain(); wg.gain.value = 0; sndLoop(ctx, SND.white).connect(wbp); wbp.connect(wg); wg.connect(out);
  const wlo = ctx.createBiquadFilter(); wlo.type = "lowpass"; wlo.frequency.value = 180; const wlg = SND.wlg = ctx.createGain(); wlg.gain.value = 0;
  sndLoop(ctx, SND.brown).connect(wlo); wlo.connect(wlg); wlg.connect(out);   // the low buffeting rumble of a strong wind
  const hbp = SND.hbp = ctx.createBiquadFilter(); hbp.type = "bandpass"; hbp.Q.value = 14; hbp.frequency.value = 700;
  const hg = SND.hg = ctx.createGain(); hg.gain.value = 0; sndLoop(ctx, SND.white).connect(hbp); hbp.connect(hg); hg.connect(out);
  // Sea: a distant roar under everything when the waves are big, and each wave played on its own (sndWave).
  const slp = SND.slp = ctx.createBiquadFilter(); slp.type = "lowpass"; slp.frequency.value = 400;
  const sg = SND.sg = ctx.createGain(); sg.gain.value = 0; sndLoop(ctx, SND.brown).connect(slp); slp.connect(sg); sg.connect(out);
  SND.next = ctx.currentTime + 0.4; SND.timer = setInterval(sndTick, 120); return true; }
const clamp01 = v => Math.max(0, Math.min(1, v));
function sndSet(hr) { SND.k = hr?.k ?? 0; SND.g = Math.max(SND.k, hr?.g ?? SND.k); SND.x = hr?.x ?? 0; SND.p = hr?.p ?? 6; }
// One wave reaching the shore: it builds, breaks (a bright crash, with a low thump when it's big) and washes up the beach.
function sndWave(t0, s) {
  const ctx = SND.ctx, src = ctx.createBufferSource(), lp = ctx.createBiquadFilter(), g = ctx.createGain();
  src.buffer = SND.white; lp.type = "lowpass"; src.connect(lp); lp.connect(g); g.connect(SND.out);
  const lap = s < 0.12, peak = lap ? 0.05 + 0.25 * s : 0.08 + 0.55 * Math.pow(s, 1.1), rise = lap ? 0.35 : 0.4 + 0.9 * s, wash = lap ? 0.9 : 1.2 + 3.8 * s;
  lp.frequency.setValueAtTime(lap ? 900 : 500, t0); lp.frequency.linearRampToValueAtTime(lap ? 1800 : 1800 + 3500 * s, t0 + rise); lp.frequency.exponentialRampToValueAtTime(lap ? 700 : 900, t0 + rise + wash);
  g.gain.setValueAtTime(0.0001, t0); g.gain.exponentialRampToValueAtTime(peak, t0 + rise); g.gain.exponentialRampToValueAtTime(0.0001, t0 + rise + wash);
  src.start(t0, Math.random() * 2); src.stop(t0 + rise + wash + 0.1);
  if (lap) {   // a small second slap as the little wave runs back
    const s2 = ctx.createBufferSource(), bp = ctx.createBiquadFilter(), g2 = ctx.createGain(), t1 = t0 + rise + 0.45; s2.buffer = SND.white; bp.type = "bandpass"; bp.frequency.value = 1400; bp.Q.value = 1.2;
    s2.connect(bp); bp.connect(g2); g2.connect(SND.out); g2.gain.setValueAtTime(0.0001, t1); g2.gain.exponentialRampToValueAtTime(peak * 0.6, t1 + 0.08); g2.gain.exponentialRampToValueAtTime(0.0001, t1 + 0.5);
    s2.start(t1, Math.random() * 2); s2.stop(t1 + 0.6); }
  if (s > 0.35) {   // the thump of a big wave breaking
    const b = ctx.createBufferSource(), lo = ctx.createBiquadFilter(), gb = ctx.createGain(), tb = t0 + rise * 0.92; b.buffer = SND.brown; lo.type = "lowpass"; lo.frequency.value = 160;
    b.connect(lo); lo.connect(gb); gb.connect(SND.out); gb.gain.setValueAtTime(0.0001, tb); gb.gain.exponentialRampToValueAtTime(1.6 * Math.pow(s, 1.5), tb + 0.06); gb.gain.exponentialRampToValueAtTime(0.0001, tb + 1.4 + s);
    b.start(tb, Math.random() * 2); b.stop(tb + 1.6 + s); } }
function sndTick() {
  const ctx = SND.ctx; if (!ctx || !SND.on) return; const t = ctx.currentTime, set = (prm, v, tc) => prm.setTargetAtTime(v, t, tc);
  // Wind: silent below 1.5 knots, full at 50 knots and above; gusts swing it around the average.
  const lv = clamp01((SND.k - 1.5) / 48.5), gr = SND.k > 0 ? clamp01((SND.g - SND.k) / Math.max(SND.k, 4)) : 0;
  if (t >= SND.gustAt) { SND.gv = lv ? 1 + gr * (Math.random() * 1.6 - 0.6) : 0; SND.gustAt = t + 0.6 + Math.random() * (2.4 - 1.4 * gr); }
  const gv = SND.gv ?? 1, amp = Math.pow(lv, 1.1) * 0.5 * gv;
  set(SND.wg.gain, amp, 0.5); set(SND.wbp.frequency, 260 + 1100 * lv * Math.min(1.4, gv), 0.6);
  set(SND.wlg.gain, Math.pow(lv, 1.6) * 0.9 * gv, 0.4);
  set(SND.hg.gain, Math.pow(clamp01((SND.k - 22) / 28), 1.4) * 0.35 * gv, 0.4); set(SND.hbp.frequency, 520 + 700 * lv + 140 * (gv - 1), 0.5);
  // Sea: silent with no waves; a size from 0 (flat) to 1 (3m+ largest waves).
  const s = SND.x < 0.05 ? 0 : clamp01(SND.x / 3);
  set(SND.sg.gain, Math.pow(s, 1.6) * 0.45, 1.5); set(SND.slp.frequency, 250 + 450 * s, 1.5);
  if (s > 0 && t >= SND.next - 0.15) { sndWave(Math.max(t, SND.next), s); const per = Math.max(3, Math.min(16, SND.p || 6)); SND.next = Math.max(t, SND.next) + per * (0.8 + 0.4 * Math.random()); }
  else if (!s) SND.next = t + 1; }
function sndToggle() {
  if (!SND.ctx && !sndStart()) return;
  SND.on = !SND.on; const ctx = SND.ctx;
  if (SND.on) { ctx.resume(); SND.out.gain.setTargetAtTime(0.9, ctx.currentTime, 0.3); SND.next = ctx.currentTime + 0.3; sndTick(); }
  else SND.out.gain.setTargetAtTime(0, ctx.currentTime, 0.15);
  const b = $("soundBtn"); b.classList.toggle("on", SND.on); b.setAttribute("aria-pressed", SND.on); b.setAttribute("aria-label", SND.on ? "Turn sound off" : "Turn sound on"); }
document.addEventListener("visibilitychange", () => { if (!SND.ctx) return; if (document.hidden) SND.ctx.suspend(); else if (SND.on) SND.ctx.resume(); });

// ---------- Seagulls ----------
// Two gulls glide across the scene the way the wind blows, faster in stronger wind. A third stands on the wet sand facing
// into the wind; now and then it takes off into the wind, turns and glides away downwind, and later another one comes
// in against the wind to land, again facing into it, as gulls do. Seen from above, with a soft shadow on the sea or sand.
// Light on the battery: about 30 frames a second, and it stops when the page is hidden or the scene is off screen.
const G = { layer: null, gl: [], last: 0, run: false, vis: true, still: matchMedia("(prefers-reduced-motion: reduce)").matches };
const gullPath = s => { const h = (sg) => `Q${3.2} ${sg * s * 0.42} ${-3.6} ${sg * s}Q${-1.2} ${sg * s * 0.5} ${-2.6} ${sg * 1.4}`;   // cranked gull wings
  return s < 3 ? "M6 0Q4 -2.2 -1 -2.3L-7.5 -0.8L-8.5 0L-7.5 0.8L-1 2.3Q4 2.2 6 0Z" : `M6 0Q4 -1.5 1.4 -1.6${h(-1)}L-6 -1.3L-8 0L-6 1.3L-2.6 1.4Q${-1.2} ${s * 0.5} ${-3.6} ${s}Q${3.2} ${s * 0.42} 1.4 1.6Q4 1.5 6 0Z`; };
const gullSpeed = () => Math.min(95, 20 + G.k * 2.4);
function gullSpawn(g, first) {   // a gliding gull enters on the upwind side
  const dx = Math.cos(G.ang), dy = Math.sin(G.ang), R = Math.hypot(G.w, G.h) / 2 + 30, off = (Math.random() - 0.5) * 0.7 * Math.min(G.w, G.h);
  const c = [G.w / 2, (G.top + G.shore) / 2], back = first ? (Math.random() * 1.4 - 0.2) * R : R;
  Object.assign(g, { x: c[0] - dx * back - dy * off, y: c[1] - dy * back + dx * off, hd: G.ang, alt: 1, flap: 0, flapT: Math.random() * 4, sp: gullSpeed() * (0.85 + 0.3 * Math.random()), wait: first ? 0 : 1 + Math.random() * 4 });
}
// One gull further out, riding the wind along the open sea at the top of the picture (William: fills the space up there).
// It drifts across with the wind's sideways part, a little smaller as it's further away, with a gentle rise and fall.
function highSpawn(g, first) {
  const dir = Math.cos(G.ang) >= 0 ? 1 : -1;
  Object.assign(g, { dir, x: first ? G.w * (0.15 + 0.7 * Math.random()) : (dir > 0 ? -40 : G.w + 40), y0: G.band[0] + (G.band[1] - G.band[0]) * (0.35 + 0.3 * Math.random()),
    ph: Math.random() * 6, alt: 1, flap: 0, flapT: 2 + Math.random() * 4, sp: Math.max(14, gullSpeed() * (0.35 + 0.5 * Math.abs(Math.cos(G.ang)))), wait: first ? 0 : 2 + Math.random() * 5 }); g.y = g.y0; g.hd = dir > 0 ? 0 : Math.PI;
}
function gullsReset() {
  if (!G.layer) return;
  const into = G.ang + Math.PI;
  if (!G.gl.length) { G.gl = [{ kind: "high" }, { kind: "glide" }, { kind: "beach", st: "stand", t: 4 + Math.random() * 4 }]; }
  G.gl.forEach(g => { if (g.kind === "high") highSpawn(g, true); else if (g.kind === "glide") gullSpawn(g, true); else Object.assign(g, { st: "stand", t: 3 + Math.random() * 5, x: G.spot[0], y: G.spot[1], hd: into, alt: 0, flap: 0 }); });
  gullsDraw(); gullsRun();
}
function gullsStep(dt) {
  const into = G.ang + Math.PI, sp = gullSpeed(), out = g => g.x < -40 || g.x > G.w + 40 || g.y < -40 || g.y > G.h + 40;
  const flapping = (g, dt, on) => { g.flap = on ? g.flap + dt * 14 : g.flap * Math.pow(0.02, dt); };
  for (const g of G.gl) {
    if (g.kind === "high") {
      if (g.wait > 0) { g.wait -= dt; continue; }
      g.ph += dt; g.x += g.dir * g.sp * dt; g.y = g.y0 + Math.sin(g.ph * 0.7) * Math.min(8, (G.band[1] - G.band[0]) * 0.25);
      g.hd = (g.dir > 0 ? 0 : Math.PI) + g.dir * Math.cos(g.ph * 0.7) * 0.12;   // banks gently with the rise and fall
      g.flapT -= dt; flapping(g, dt, g.flapT < 0.7 && g.flapT > 0); if (g.flapT < 0) g.flapT = 4 + Math.random() * 5;
      if (g.x < -45 || g.x > G.w + 45) highSpawn(g, false);
      continue; }
    if (g.kind === "glide") {
      if (g.wait > 0) { g.wait -= dt; continue; }
      g.x += Math.cos(g.hd) * g.sp * dt; g.y += Math.sin(g.hd) * g.sp * dt;
      g.flapT -= dt; flapping(g, dt, g.flapT < 0.8 && g.flapT > 0); if (g.flapT < 0) g.flapT = 3 + Math.random() * 4;
      if (out(g)) gullSpawn(g, false);
      continue; }
    g.t -= dt;
    if (g.st === "stand") { g.hd = into; if (g.t < 0) Object.assign(g, { st: "takeoff", t: 2.4 }); }
    else if (g.st === "takeoff") {   // lifts off into the wind, flapping hard, slow over the ground
      g.x += Math.cos(into) * 22 * dt; g.y += Math.sin(into) * 22 * dt; g.alt = Math.min(1, g.alt + dt / 2.4); flapping(g, dt, true);
      if (g.t < 0) Object.assign(g, { st: "away" }); }
    else if (g.st === "away") {      // turns and glides off downwind
      let d = G.ang - g.hd; d = Math.atan2(Math.sin(d), Math.cos(d)); g.hd += Math.sign(d) * Math.min(Math.abs(d), 2.2 * dt);
      const v = Math.abs(d) < 0.3 ? sp : sp * 0.4; g.x += Math.cos(g.hd) * v * dt; g.y += Math.sin(g.hd) * v * dt; flapping(g, dt, Math.abs(d) > 0.3);
      if (out(g)) Object.assign(g, { st: "gone", t: 4 + Math.random() * 6 }); }
    else if (g.st === "gone") { if (g.t < 0) { const L = 150, T = 5;   // comes back in against the wind to land
      Object.assign(g, { st: "land", t: T, T, x: G.spot[0] + Math.cos(G.ang) * L, y: G.spot[1] + Math.sin(G.ang) * L, hd: into, alt: 1 }); } }
    else if (g.st === "land") { const u = 1 - Math.max(0, g.t) / g.T, e = 1 - Math.pow(1 - u, 2), L = 150;
      g.x = G.spot[0] + Math.cos(G.ang) * L * (1 - e); g.y = G.spot[1] + Math.sin(G.ang) * L * (1 - e); g.alt = 1 - e; g.hd = into; flapping(g, dt, u > 0.7);
      if (g.t < 0) Object.assign(g, { st: "stand", t: 8 + Math.random() * 10, x: G.spot[0], y: G.spot[1], alt: 0 }); }
  }
}
// Detailed herring gull (William's pick, 18 Dec), drawn heading along +x, wings along ±y.
const qpts = (p0, c, p1, n) => Array.from({ length: n + 1 }, (_, i) => { const t = i / n, u = 1 - t; return [u * u * p0[0] + 2 * u * t * c[0] + t * t * p1[0], u * u * p0[1] + 2 * u * t * c[1] + t * t * p1[1]]; });
const poly = p => "M" + p.map(([x, y]) => x.toFixed(2) + " " + y.toFixed(2)).join("L") + "Z";
// Detailed herring gull seen from above: pale grey wings with black tips, white body and tail, yellow bill with a red spot.
function gullDetail(s, shadow) {
  // Flying, seen from above: one smooth outline from bill to tail, the wings growing out of the body with broad roots.
  const half = sg => [[6.2, 0], [5.5, sg * 0.55], [4.4, sg * 0.95], [3.2, sg * 1.2],
    ...qpts([2.4, sg * 1.3], [4.0, sg * s * 0.5], [-1.4, sg * s], 14), ...qpts([-1.4, sg * s], [-4.4, sg * s * 0.45], [-3.4, sg * 1.2], 14).slice(1),
    [-4.6, sg * 1.0], [-6.4, sg * 1.05], [-7.2, sg * 0.6], [-7.4, 0]];
  const outline = [...half(1), ...half(-1).reverse()];
  if (shadow) return `<path d="${poly(outline)}"/>`;
  const wing = sg => [...qpts([2.6, sg * 0.5], [4.0, sg * s * 0.5], [-1.4, sg * s], 14), ...qpts([-1.4, sg * s], [-4.4, sg * s * 0.45], [-3.6, sg * 0.5], 14).slice(1)];
  const tips = [1, -1].map(sg => poly(wing(sg).filter(([, y]) => Math.abs(y) > s * 0.72))).join("");
  const body = "M6 0Q5.4 -0.9 4 -1.05Q1 -1.35 -3.5 -1Q-6.4 -0.9 -7.2 0Q-6.4 0.9 -3.5 1Q1 1.35 4 1.05Q5.4 0.9 6 0Z";
  return `<path d="${poly(outline)}" fill="#FFFFFF" stroke="#20243F" stroke-opacity="0.4" stroke-width="0.5" stroke-linejoin="round"/>` +
    `<path d="${poly(wing(1))}${poly(wing(-1))}" fill="#B4BFCA"/><path d="${tips}" fill="#1E2230"/>` +
    `<path d="${body}" fill="#FFFFFF"/><path d="M5.2 -0.38L6.9 0L5.2 0.38Z" fill="#F2B632"/><circle cx="6.1" cy="0.2" r="0.24" fill="#D7362B"/>`;
}
// Standing on the sand, seen from the side (facing +x): white head and breast, grey back, black wingtips, yellow bill, pink legs.
function gullStand(shadow) {
  if (shadow) return `<ellipse cx="-0.6" cy="0.2" rx="4.6" ry="0.9"/>`;
  return `<path d="M0.4 -1L0.6 0M1.8 -1L2 0" stroke="#D99A8B" stroke-width="0.45" stroke-linecap="round"/>` +
    `<path d="M5.1 -6.9Q4.8 -8.4 3.1 -8.3Q1.6 -8.2 1.5 -6.6Q1.4 -5.2 -0.6 -4.7L-6.9 -3.1L-6.7 -2.6Q-3 -1 0.9 -0.9Q3.6 -1 3.9 -3.6Q4 -5 4.9 -5.9Z" fill="#FFFFFF" stroke="#20243F" stroke-opacity="0.4" stroke-width="0.4" stroke-linejoin="round"/>` +
    `<path d="M1.6 -5.6Q-2.6 -5.4 -6.9 -3.1Q-3 -2.2 1.4 -3Q2.3 -4.4 1.6 -5.6Z" fill="#B4BFCA"/><path d="M-4.6 -3.9L-7.2 -3.05L-4.4 -2.75Z" fill="#1E2230"/>` +
    `<path d="M4.9 -7.1L6.9 -6.6L4.9 -6.1Z" fill="#F2B632"/><circle cx="6.1" cy="-6.45" r="0.22" fill="#D7362B"/><circle cx="3.6" cy="-7.4" r="0.32" fill="#20243F"/>`;
}
// Herring gull, version 2 (?look=new): proportions from photos of herring gulls overhead. The wings are long and narrow
// (wingspan about 2.3 times the body length), with a broad inner wing (the "arm") straight out from the body and a
// swept-back, pointed outer wing (the "hand") from the wrist. Silver-grey back and wings in one piece, with a thin white
// trailing edge; black wingtips with small white "mirror" spots; white head, rump and square tail; yellow bill, red spot.
function gullTop2(s, shadow) {
  // s: how far the wings reach (11 = gliding, smaller in the middle of a wingbeat). The wing is drawn for a full glide and
  // pulled in towards the body for the wingbeat.
  const k = Math.max(0.3, Math.min(1, (s * 1.45 - 1.3) / 14.7)), W = (x, y) => [x, Math.sign(y) * (1.3 + (Math.abs(y) - 1.3) * k)];
  const LE = [[2.4, 1.3], [3.0, 4], [3.3, 7], [2.5, 9.6], [0.4, 12.6], [-2.4, 15], [-4.6, 16.1]];           // straight arm, wrist, swept-back hand to a sharp tip
  const TE = [[-4.6, 16.1], [-4.7, 15.2], [-4, 12.6], [-3.3, 10.2], [-2.7, 8], [-2.7, 5.4], [-2.5, 2.6], [-2.5, 1.2]];   // trailing edge back to the body
  const wing = sg => [...LE, ...TE.slice(1)].map(([x, y]) => W(x, sg * y));
  const half = sg => [[7.1, 0], [6.1, sg * 0.3], [5.4, sg * 0.6], [4.5, sg * 1.05], [3.3, sg * 1.3], ...wing(sg), [-4.4, sg * 1.05], [-6.7, sg * 1.15], [-7.4, sg * 0.6], [-7.5, 0]];
  const outline = [...half(1), ...half(-1).reverse()];
  if (shadow) return `<path d="${poly(outline)}"/>`;
  const line = p => "M" + p.map(([x, y]) => x.toFixed(2) + " " + y.toFixed(2)).join("L");
  const tip = sg => poly([...LE.filter(([, y]) => y >= 12.6), ...TE.slice(1, 3), [-4.3, 13.3], [-1.4, 12.1]].map(([x, y]) => W(x, sg * y)));
  const spot = sg => { const [x, y] = W(-3.6, sg * 15.1); return `<circle cx="${x}" cy="${y.toFixed(2)}" r="0.42" fill="#FFFFFF"/>`; };
  const trail = sg => line(TE.slice(3, 7).map(([x, y]) => W(x + 0.2, sg * y)));
  const mantle = "M3.3 -1.15Q0 -1.4 -3.8 -1Q-4.4 0 -3.8 1Q0 1.4 3.3 1.15Q3.7 0 3.3 -1.15Z";
  return `<path d="${poly(outline)}" fill="#FFFFFF" stroke="#20243F" stroke-opacity="0.35" stroke-width="0.4" stroke-linejoin="round"/>` +
    `<path d="${poly(wing(1))}${poly(wing(-1))}${mantle}" fill="#AEB9C5"/>` +
    `<path d="${trail(1)}${trail(-1)}" fill="none" stroke="#FFFFFF" stroke-width="0.3" stroke-linecap="round" opacity="0.9"/>` +
    `<path d="${tip(1)}${tip(-1)}" fill="#1B1F2B"/>${spot(1)}${spot(-1)}` +
    `<path d="M5.8 -0.34Q6.6 -0.28 7.4 0Q6.6 0.28 5.8 0.34Z" fill="#F2B632"/><circle cx="6.8" cy="0.13" r="0.18" fill="#D7362B"/>`;
}
function gullStand2(shadow) {
  if (shadow) return `<ellipse cx="-0.8" cy="0.1" rx="5.6" ry="1"/>`;
  const leg = "#E3A396";
  return `<path d="M0.3 -3L0.45 -0.35M1.6 -3L1.4 -0.25" stroke="${leg}" stroke-width="0.6" stroke-linecap="round"/>` +
    `<path d="M-0.5 -0.25L1.6 -0.1M0.6 -0.35L2.8 -0.2" stroke="${leg}" stroke-width="0.5" stroke-linecap="round"/>` +
    `<path d="M-5 -3.4C-3.4 -2.9 -1.5 -2.5 0.2 -2.6C2.2 -2.8 3.7 -3.8 4 -5.6C4.1 -6.6 3.8 -7.2 4.3 -7.9C4.5 -8.2 4.6 -8.6 4.6 -9C4.7 -9.7 4.2 -10.2 3.4 -10.3C2.5 -10.4 1.6 -10 1.4 -9.1C1.2 -8.3 1 -7.9 0.3 -7.6C-0.8 -7.3 -3 -6.4 -5.4 -5.3L-7.6 -4.4L-7.6 -4L-5 -3.4Z" fill="#FFFFFF" stroke="#20243F" stroke-opacity="0.35" stroke-width="0.3" stroke-linejoin="round"/>` +
    `<path d="M2.7 -6.9C1.6 -7.6 0 -7.4 -1.4 -7C-3 -6.4 -4.6 -5.6 -5.9 -5L-5.4 -4.4C-3.6 -4.1 -1 -4 1.6 -4.5C2.8 -5 3.3 -6.1 2.7 -6.9Z" fill="#AEB9C5"/>` +
    `<path d="M-1.6 -4.45C-2.7 -4.6 -3.6 -4.9 -4.4 -5.3" fill="none" stroke="#FFFFFF" stroke-width="0.28" stroke-linecap="round"/>` +
    `<path d="M-3.9 -5.6L-9.1 -4.35L-8.9 -3.95L-3.7 -4.55Z" fill="#1B1F2B"/><circle cx="-8.75" cy="-4.15" r="0.28" fill="#FFFFFF"/><circle cx="-7.2" cy="-4.5" r="0.2" fill="#FFFFFF"/>` +
    `<path d="M4.4 -9.35L6.3 -9.2C6.85 -9.15 7.1 -8.9 7 -8.55L6.8 -8.4L6.25 -8.05L5.6 -8.25L4.5 -8.4Z" fill="#F2B632"/><circle cx="6.15" cy="-8.3" r="0.24" fill="#D7362B"/>` +
    `<circle cx="3.55" cy="-9.4" r="0.36" fill="#E8A33A"/><circle cx="3.55" cy="-9.4" r="0.27" fill="#F4E9A8"/><circle cx="3.6" cy="-9.4" r="0.13" fill="#20243F"/>`;
}
// ---------- The seal (William, 20 Dec; preview with ?seal=1) ----------
// A seal in the water off the beach, on a 32 s loop: its head pops up and looks at the beach, goes down, comes up again
// further along and swims on the surface a while (head and a low back showing, a V of wake behind), then rolls under.
// Drawn in local units with the water surface at y 0; anything below the surface is clipped off.
const SEAL = new URLSearchParams(location.search).get("seal") !== "0";   // live for all (William, 20 Dec); ?seal=0 hides it
const SEAL_C = { body: "#545B64", dark: "#40464E", muzzle: "#7A818A", eye: "#14171C" };
function sealHead(turn) {   // facing the beach, "bottling": a thick neck rises out of the water and runs smoothly into the head; turn -1..1 looks left/right
  const t = turn * 1.0, m = t * 0.8;
  return `<path d="M-7.2 1C-6.8 -2.6 -5.6 -5 -5 -7.4C-4.6 -10.6 -2.6 -12.6 0 -12.6C2.6 -12.6 4.6 -10.6 5 -7.4C5.6 -5 6.8 -2.6 7.2 1Z" fill="${SEAL_C.body}"/>` +
    `<path d="M-3.6 -11.2Q0 -13.4 3.6 -11.2Q0 -12 -3.6 -11.2Z" fill="${SEAL_C.dark}" opacity="0.5"/>` +
    `<path d="M-6.6 0C-6 -2.2 -4.6 -3.4 -3 -3.8M6.6 0C6 -2.2 4.6 -3.4 3 -3.8" stroke="${SEAL_C.dark}" stroke-width="0.7" fill="none" opacity="0.55"/>` +    // where the neck meets the shoulders
    `<ellipse cx="${m}" cy="-4.4" rx="2.6" ry="0.7" fill="${SEAL_C.dark}" opacity="0.45"/>` +                                              // shadow under the chin
    `<path d="M${-2.9 + m} -6.2C${-2.9 + m} -7.9 ${2.9 + m} -7.9 ${2.9 + m} -6.2C${2.9 + m} -4.6 ${1.4 + m} -4.3 ${m} -4.3C${-1.4 + m} -4.3 ${-2.9 + m} -4.6 ${-2.9 + m} -6.2Z" fill="${SEAL_C.muzzle}"/>` +
    `<ellipse cx="${-1.9 + t}" cy="-9.3" rx="0.95" ry="1.05" fill="${SEAL_C.eye}"/><ellipse cx="${1.9 + t}" cy="-9.3" rx="0.95" ry="1.05" fill="${SEAL_C.eye}"/>` +
    `<circle cx="${-1.65 + t}" cy="-9.65" r="0.28" fill="#fff" opacity="0.8"/><circle cx="${2.15 + t}" cy="-9.65" r="0.28" fill="#fff" opacity="0.8"/>` +
    `<path d="M${-0.3 + m} -7.1l-0.5 0.65M${0.3 + m} -7.1l0.5 0.65" stroke="${SEAL_C.eye}" stroke-width="0.45" fill="none" stroke-linecap="round"/>` +
    `<path d="M${-2.4 + m} -5.8l-2.8 -0.5M${-2.4 + m} -5.3l-2.8 0.3M${2.4 + m} -5.8l2.8 -0.5M${2.4 + m} -5.3l2.8 0.3" stroke="#fff" stroke-width="0.2" opacity="0.7"/>`;
}
function sealSide(hump) {   // swimming to the right: rounded crown, dog-like snout, a low back behind
  return `<path d="M-3 0.6C-4.6 ${(0.4 - 1.9 * hump).toFixed(2)} -10 ${(0.4 - 1.9 * hump).toFixed(2)} -15.5 0.8Z" fill="${SEAL_C.dark}"/>` +
    `<path d="M-3.8 0.4C-4.2 -4 -1.6 -6.8 1.2 -6.2C3 -5.8 3.8 -4.4 5.6 -3.2C6.5 -2.5 6.1 -1.1 4.8 -1C3.7 -0.9 3.2 0.4 2.6 0.4Z" fill="${SEAL_C.body}"/>` +
    `<path d="M3.2 -3.6C4.4 -3.2 5.4 -2.9 6 -2.4C6 -1.4 5.2 -1 4.4 -1.1C3.6 -1.3 3.2 -2.3 3.2 -3.6Z" fill="${SEAL_C.muzzle}"/>` +
    `<circle cx="1.6" cy="-4.4" r="0.85" fill="${SEAL_C.eye}"/><circle cx="1.85" cy="-4.65" r="0.25" fill="#fff" opacity="0.8"/>` +
    `<path d="M5.5 -2.7l0.5 0.2" stroke="${SEAL_C.eye}" stroke-width="0.45" stroke-linecap="round"/><path d="M4.6 -1.9l3 -0.6M4.6 -1.5l3 0.3" stroke="#fff" stroke-width="0.22" opacity="0.7"/>`;
}
function sealStep(dt) {
  const S = G.seal; if (!S?.el) return;
  const pick = () => { S.x = S.xa + (S.xb - S.xa) * (0.15 + 0.5 * Math.random()); S.y = S.ya + (S.yb - S.ya) * Math.random(); };
  if (S.x == null) pick();
  const before = S.t % 32; S.t += dt; const c = S.t % 32;
  if (c < before) { pick(); }                                                    // a new loop: somewhere else
  if (before < 8 && c >= 8) { S.dir = -1; S.x = Math.max(S.x, S.xa + (S.xb - S.xa) * 0.7); }   // comes up again and swims LEFT, away from you (William)
  const ss = (a, b, x) => { const u = Math.max(0, Math.min(1, (x - a) / (b - a))); return u * u * (3 - 2 * u); };
  let body = "", sink = 12, wake = "", ring = 0, rx = 0;
  if (c < 6) {                                   // pops up, looks at the beach, looks around, goes down
    sink = 15 * (1 - ss(0, 1.1, c)) + 15 * ss(4.6, 5.8, c) - 0.5 * Math.sin(c * 2.2) * ss(1, 1.6, c) * (1 - ss(4.4, 4.8, c));
    const turn = Math.sin(Math.max(0, c - 1.6) * 1.3) * ss(1.6, 2.2, c) * (1 - ss(4, 4.6, c));
    body = sealHead(turn); ring = c; rx = 7.6;
  } else if (c >= 8.5 && c < 21) {               // comes up and swims on the surface, then rolls under
    const u = c - 8.5; if (u > 0.8 && u < 10.2) S.x += S.dir * 3.2 * S.s * dt;
    sink = 12 * (1 - ss(0, 1, u)) + 12 * ss(10.4, 11.8, u) - 0.35 * Math.sin(u * 3);
    const hump = 0.6 + 2.2 * Math.exp(-Math.pow((u - 10.9) / 0.6, 2)) + 0.25 * Math.sin(u * 3 + 1);
    body = `<g transform="scale(${S.dir} 1)">${sealSide(hump)}</g>`; ring = u; rx = 7;
    const wl = 16 * ss(0.8, 2, u) * (1 - ss(10.2, 11, u));
    if (wl > 0.5) wake = `<path d="M${S.dir * 5} 0.3L${-S.dir * wl} 2.4M${S.dir * 5} -0.1L${-S.dir * wl} -1.2" stroke="#fff" stroke-width="0.6" stroke-linecap="round" opacity="0.55" fill="none"/>`;
  }
  // A ring of ripples spreads out where the head breaks the surface (as it comes up and as it goes down).
  const rp = (a) => { const k = ss(0, 1, a / 2.2); return a > 0 && a < 2.2 ? `<ellipse cx="0" cy="0" rx="${(rx + 9 * k).toFixed(2)}" ry="${((rx + 9 * k) * 0.28).toFixed(2)}" fill="none" stroke="#fff" stroke-width="0.45" opacity="${(0.5 * (1 - k)).toFixed(2)}"/>` : ""; };
  const r1 = rp(ring), r2 = c < 6 ? rp(c - 4.8) : c >= 8.5 && c < 21 ? rp(c - 8.5 - 10.6) : "";
  const vis = sink < 14.8, wet = vis ? `<ellipse cx="${c >= 8.5 ? -2 * S.dir : 0}" cy="0.2" rx="${rx}" ry="${(rx * 0.26).toFixed(2)}" fill="none" stroke="#fff" stroke-width="0.45" opacity="0.45"/>` +
    `<ellipse cx="${c >= 8.5 ? -4 * S.dir : 0}" cy="2" rx="${rx * 0.9}" ry="1.8" fill="#0B2545" opacity="0.18"/>` : "";
  S.el.innerHTML = `<g transform="translate(${S.x.toFixed(1)} ${S.y.toFixed(1)}) scale(${S.s.toFixed(3)})">${wake}${wet}${r1}${r2}` +
    (vis ? `<g clip-path="url(#sealClip)"><g transform="translate(0 ${sink.toFixed(2)})">${body}</g></g>` : "") + `</g>`;
}
function gullsDraw() {
  if (!G.layer) return;
  const shape = LOOK ? gullTop2 : gullDetail, stand = LOOK ? gullStand2 : gullStand;
  G.layer.innerHTML = G.gl.filter(g => !(g.kind !== "beach" && g.wait > 0) && g.st !== "gone").map(g => {
    const sc = G.gs * (g.kind === "high" ? 0.8 : 1 + 0.15 * g.alt), s = g.alt > 0.04 ? 11 * (1 - 0.45 * Math.abs(Math.sin(g.flap))) : 2.2, so = G.gs * (1.5 + 9 * g.alt), deg = (g.hd * 180 / Math.PI).toFixed(0);
    if (g.alt <= 0.04) { const f = Math.cos(g.hd) < 0 ? -1 : 1, k = (G.gs * 1.05).toFixed(2);   // on the sand: side view, facing into the wind
      return `<g transform="translate(${g.x.toFixed(1)} ${g.y.toFixed(1)}) scale(${f * k} ${k})" fill="#7A5A30" opacity="0.3">${stand(true)}</g>` +
        `<g transform="translate(${g.x.toFixed(1)} ${g.y.toFixed(1)}) scale(${f * k} ${k})">${stand(false)}</g>`; }
    return `<g transform="translate(${(g.x + so).toFixed(1)} ${(g.y + so * 1.3).toFixed(1)}) rotate(${deg}) scale(${sc.toFixed(2)})" fill="#0A2A3A" color="#0A2A3A" opacity="${(0.22 - 0.1 * g.alt).toFixed(2)}">${shape(s, true)}</g>` +
      `<g transform="translate(${g.x.toFixed(1)} ${g.y.toFixed(1)}) rotate(${deg}) scale(${sc.toFixed(2)})">${shape(s, false)}</g>`; }).join("");
}
window.tcDebug = { G, gullsDraw };   // for design checks
function gullsFrame(t) {
  if (!G.run) return;
  if (t - G.last >= 32) { const dt = Math.min(0.1, (t - (G.last || t)) / 1000); gullsStep(dt); gullsDraw(); sealStep(dt); seaStep(dt); swellStep(dt); boatStep(dt); mapStep(dt); G.tt = (G.tt ?? 0) + dt; youDraw(G.tt); G.last = t; }
  requestAnimationFrame(gullsFrame);
}
function swellStep(dt) { const S = G.sw; if (!S?.el) return; S.ph += dt / (S.per * 0.5); S.n = (S.n ?? 0) + 1;
  if (S.n % 2 === 0) { S.el.setAttribute("d", S.bands(S.ph)); }
  const B = G.ww; if (B?.bands?.length) B.bands.forEach((g, k) => { const u = ((S.ph * 0.5 + k / B.nb) % 1 + 1) % 1;   // u: 0 at the outer break, 1 at the waterline
    g.setAttribute("transform", `translate(0 ${(-B.dMax * (1 - u)).toFixed(1)})`); g.setAttribute("opacity", Math.min(u / 0.08, 1 - 0.75 * u).toFixed(2)); });
  const F = G.ww; if (F?.el) { F.off = ((F.off + F.v * dt) % F.w + F.w) % F.w; F.el.setAttribute("transform", `translate(${F.off.toFixed(1)} 0)`); }   // the bands at 15 frames a second: smooth enough, lighter on the battery
  const since = ((S.ph - 0.02) % 1 + 1) % 1, burst = Math.exp(-since * 5) * Math.min(1, since * 40);   // a band reaches the shore as ph passes a whole number
  S.surf.setAttribute("opacity", (Math.min(0.85, 0.3 + 0.2 * S.hgt) * burst).toFixed(2));
  S.surf.setAttribute("transform", `translate(0 ${(S.hgt * 3 * burst).toFixed(1)})`); }
// The boat sails slowly along its track, then comes round again from the other side.
function boatStep(dt) { const B = G.boat; if (!B?.el) return; B.u = (B.u + dt / B.dur) % 1;
  const x = B.p0[0] + (B.p1[0] - B.p0[0]) * B.u, y = B.p0[1] + (B.p1[1] - B.p0[1]) * B.u, k = B.bs * (0.8 + 0.2 * (y - B.yTop) / Math.max(1, B.yBot - B.yTop));
  B.el.setAttribute("transform", `translate(${x.toFixed(1)} ${y.toFixed(1)}) scale(${k.toFixed(3)})`);
  B.el.setAttribute("opacity", Math.min(1, B.u / 0.06, (1 - B.u) / 0.06).toFixed(2)); }
function seaStep(dt) { const d = G.drift; if (!d?.el) return; d.off = ((d.off + d.v * dt) % d.W + d.W) % d.W; d.el.setAttribute("transform", `translate(${d.off.toFixed(2)} 0)`); }
function gullsRun() { const on = !G.still && G.vis && !document.hidden; if (on && !G.run) { G.run = true; G.last = 0; requestAnimationFrame(gullsFrame); } else if (!on) G.run = false; }
document.addEventListener("visibilitychange", gullsRun);
new IntersectionObserver(es => { G.vis = es[0].isIntersecting; gullsRun(); }).observe($("scene"));

// ---------- Weather icons ----------
const ICON = {
  sun: '<circle cx="12" cy="12" r="4.5" fill="#20243F"/><g stroke="#20243F" stroke-width="2" stroke-linecap="round"><path d="M12 2v2.5M12 19.5V22M2 12h2.5M19.5 12H22M4.9 4.9l1.8 1.8M17.3 17.3l1.8 1.8M4.9 19.1l1.8-1.8M17.3 6.7l1.8-1.8"/></g>',
  moon: '<path d="M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z" fill="#20243F"/>',
  cloud: '<path d="M7 19h10.5a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.3 3.3 0 0 0 7 19z" fill="#20243F"/>',
  "cloud-sun": '<circle cx="8" cy="8" r="3.2" fill="#20243F"/><g stroke="#20243F" stroke-width="1.8" stroke-linecap="round"><path d="M8 1.5v1.5M1.5 8H3M3.4 3.4l1 1M12.6 3.4l-1 1"/></g><path d="M8 20h9.5a3.6 3.6 0 0 0 .4-7.2 5.4 5.4 0 0 0-10.3 1.3A3 3 0 0 0 8 20z" fill="#20243F" stroke="#FFD700" stroke-width="1.2"/>',
  fog: '<path d="M7 13h10.5a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.3 3.3 0 0 0 7 13z" fill="#20243F"/><g stroke="#20243F" stroke-width="2" stroke-linecap="round"><path d="M4 17h16M6 21h12"/></g>',
  rain: '<path d="M7 15h10.5a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.3 3.3 0 0 0 7 15z" fill="#20243F"/><g stroke="#20243F" stroke-width="2" stroke-linecap="round"><path d="M8 18l-1 3M12 18l-1 3M16 18l-1 3"/></g>',
  snow: '<path d="M7 15h10.5a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.3 3.3 0 0 0 7 15z" fill="#20243F"/><g fill="#20243F"><circle cx="8" cy="19" r="1.3"/><circle cx="12" cy="21" r="1.3"/><circle cx="16" cy="19" r="1.3"/></g>',
  storm: '<path d="M7 15h10.5a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.3 3.3 0 0 0 7 15z" fill="#20243F"/><path d="M12.5 15l-2.5 4h3l-2 4" fill="none" stroke="#20243F" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
};
const weather = h => { const c = h?.code; if (c == null) return ["cloud", "Weather"];
  if (c <= 1) return h.day === 0 ? ["moon", "Clear"] : ["sun", "Sunny"];
  if (c === 2) return h.day === 0 ? ["cloud", "Part cloud"] : ["cloud-sun", "Part cloud"];
  if (c === 3) return ["cloud", "Cloudy"];
  if (c < 50) return ["fog", "Fog"];
  if (c < 70) return ["rain", c < 60 ? "Drizzle" : "Rain"];
  if (c < 80 || c === 85 || c === 86) return ["snow", "Snow"];
  return c < 90 ? ["rain", "Showers"] : ["storm", "Storm"]; };
const ARROW = { left: '<path d="M20 12H5M11 6l-6 6 6 6"/>', right: '<path d="M4 12h15M13 6l6 6-6 6"/>', slack: '<path d="M6 12h12"/>' };

// ---------- Page ----------
let sel = null; // the hour chosen in the picker, or null for now
const viewAt = () => (sel != null && sel > Date.now() - HOUR ? sel : (sel = null, Date.now()));
// The last hour every source covers: Open-Meteo hours, Met Office levels and currents.
const lastT = () => { const ends = [D?.hours, D?.level, D?.flow].filter(x => x?.length).map(x => x[x.length - 1].t); return Math.min(Math.floor(Date.now() / HOUR) * HOUR + SPAN, ends.length ? Math.min(...ends) : Date.now() + 24 * HOUR); };

function render() {
  if (!D) return;
  const now = Date.now(), T = viewAt(), tides = tidesOf();
  // Header: weather, air temperature, tide line from 6 h ago to 18 h ahead, next high and low as "+/- m from now".
  const hn = hourAt(now), [icon, word] = weather(hn);
  $("wxIcon").innerHTML = `<svg viewBox="0 0 24 24" role="img" aria-label="${word}">${ICON[icon]}</svg>`;
  $("airT").textContent = hn?.c != null ? Math.round(hn.c) + "°C" : "–";
  // Two rows: the day's highs, then the day's lows, earliest first (like a tide table), with heights above chart datum
  // in brackets where they fit on one line, and times only where they don't.
  const line = (k, hts) => { const ps = tides.filter(p => dayKey(p.t) === dayKey(now) && p.k === k).slice(0, 2);
    return `<span><b>${k > 0 ? "High" : "Low"}</b> ${ps.length ? ps.map(p => clock(p.t) + (hts === "short" ? " " + tideH(p.h) : hts ? " (" + tideH(p.h) + ")" : "")).join(" · ") : "–"}</span>`; };
  // Right half: water temperature (today's lowest), UV index (today's peak; one decimal below 1, so a dull winter day isn't shown as 0), air pressure and visibility now.
  const today = (D.hours ?? []).filter(h => dayKey(h.t) === dayKey(now)), lowest = k => { const v = today.map(h => h[k]).filter(x => x != null); return v.length ? Math.min(...v) : null; };
  const peak = k => { const v = today.map(h => h[k]).filter(x => x != null); return v.length ? Math.max(...v) : null; };
  const sea = lowest("sea"), uv = peak("uv"), vis = hn?.vis;
  const fact = (k, v) => `<button type="button" class="fact" data-fact="${FACT_KEY[k]}"><b>${k}:</b> ${v ?? "–"}</button>`;   // dotted underline: tap for a reading
  $("facts").innerHTML = fact("Water Temp", sea != null ? Math.round(sea) + "°C" : null) + fact("UV Index", uv != null ? (uv > 0 && uv < 0.95 ? uv.toFixed(1) : Math.round(uv)) : null)
    + fact("Air Pressure", hn?.hpa != null ? Math.round(hn.hpa) + "mb" : null) + fact("Visibility", vis != null ? (vis >= 10000 ? Math.round(vis / 1000) : (vis / 1000).toFixed(1)) + "km" : null);
  const tu = $("turns");
  tu.innerHTML = tides.length ? line(1, true) + line(-1, true) : "<span><b>Tides</b> –</span>";
  // Heights always shown (William): if the lines don't fit, the text shrinks a little rather than dropping the heights.
  // First "06:03 (5.5m)" down to 12px; on narrower phones "06:03 5.5m" down to 11px.
  const fit = min => { tu.style.fontSize = ""; let fz = parseFloat(getComputedStyle(tu).fontSize);
    while (tu.scrollWidth > tu.clientWidth + 1 && fz > min) { fz -= 0.5; tu.style.fontSize = fz + "px"; } return tu.scrollWidth <= tu.clientWidth + 1; };
  if (tides.length && !fit(12)) { tu.innerHTML = line(1, "short") + line(-1, "short"); fit(10.5); }
  drawCurve(now);

  $("dayVal").textContent = F_DAY.format(new Date(T)); $("hourVal").textContent = clock(T);
  const h0 = Math.floor(now / HOUR) * HOUR, end = Math.floor(lastT() / HOUR) * HOUR;
  $("nowBtn").disabled = sel == null; $("dayPrev").disabled = $("hourPrev").disabled = sel == null;
  $("hourNext").disabled = (sel ?? h0) + HOUR > end; $("dayNext").disabled = (sel ?? h0) + HOUR > end;

  drawScene(T);
  drawMap(T);
  $("status").hidden = true;

  // Today's Tidal Intensity: a calm red gauge from the tidal coefficient; no number shown.
  document.querySelector(".gauge").hidden = !BEACH.bigTide;   // Llançà: a tide of a few centimetres has no strong springs or weak neaps to speak of
  const cf = coefOf(T), f = cf == null ? 0 : (cf - 20) / 100, mix = (a, b, t) => "#" + [0, 2, 4].map(i => Math.round(parseInt(a.slice(1 + i, 3 + i), 16) * (1 - t) + parseInt(b.slice(1 + i, 3 + i), 16) * t).toString(16).padStart(2, "0")).join("");
  { const a = moonAge(T), dw = dayWord(T); $("moonIcon").innerHTML = moonSVG(a); $("moonIcon").setAttribute("aria-label", moonName(a)); $("gaugeDay").textContent = dw; }
  const gf = $("gaugeFill"); gf.style.width = cf == null ? "0" : Math.max(4, f * 100) + "%"; gf.style.background = `linear-gradient(90deg, #E8A397, ${mix("#E8A397", "#A9443B", f)})`;
  $("gaugeTrack").setAttribute("aria-label", cf == null ? "Today's tidal intensity: not known yet" : `Today's tidal intensity: coefficient ${cf} of 120`);
  renderPlan(T);
  renderSky(T);

  // Next 12 hours, 2 hours apart: time, stream arrow, sea state word.
  if ($("cols")) $("cols").innerHTML = Array.from({ length: 6 }, (_, i) => { const at = Math.floor(now / HOUR) * HOUR + (i + 1) * 2 * HOUR, st = streamAt(at), ss = seaState(hourAt(at), st), still = !st || st.v < 0.15;
    const a = still ? "slack" : st.north ? "left" : "right", lab = still ? "Slack water" : "Stream " + sDir(st.north);
    return `<div><span class="t">${clock(at)}</span><svg viewBox="0 0 24 24" role="img" aria-label="${lab}" fill="none" stroke="${C.accent}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">${ARROW[a]}</svg><span class="v">${ss ? ss[0] : "–"}</span></div>`; }).join("");

  const parts = [];
  if (D.src.mo) parts.push((BEACH.noaa ? "NOAA tides" : BEACH.model) + " " + clock(D.src.mo)); else parts.push(BEACH.noaa ? "NOAA tides not reached: tide from Open-Meteo" : BEACH.streams ? (BEACH.rule ? "Met Office model not reached: tide and stream from Open-Meteo and the Deal rule" : "Met Office model not reached: tide from Open-Meteo, no stream forecast") : "Copernicus model not reached: sea level from Open-Meteo");
  if (!D.src.wav && !wavesPending) parts.push(BEACH.model + " waves not reached: waves from Open-Meteo");
  if (D.src.om) parts.push("Open-Meteo " + clock(D.src.om)); else parts.push("Open-Meteo not reached");
  $("updated").textContent = "Updated: " + parts.join(" · ") + ".";
}

function drawCurve(now) {
  const svg = $("tideCurve"), w = svg.clientWidth || 300, h = 24, N = 48;
  const all = Array.from({ length: N + 1 }, (_, i) => [i / N * w, levelAt(now + (i / N * 24 - 6) * HOUR)]).filter(p => p[1] != null), here = levelAt(now);
  svg.setAttribute("viewBox", `0 0 ${w} ${h}`);
  if (all.length < 8 || here == null) { svg.innerHTML = `<path d="M0 ${h / 2}H${w}" stroke="${C.accent}" stroke-width="2.5"/>`; return; }
  const vs = all.map(p => p[1]), lo = Math.min(...vs), span = Math.max(0.3, Math.max(...vs) - lo), y = v => (0.9 - 0.8 * (v - lo) / span) * h;
  svg.innerHTML = `<path d="${all.map(([x, v], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y(v).toFixed(1)).join("")}" fill="none" stroke="${C.accent}" stroke-width="2.5" stroke-linecap="round"/><circle cx="${w / 4}" cy="${y(here)}" r="4.5" fill="${C.ink}"/>`;
}

// ---------- Map strip: the beach from above, sea at the top, with where you stand and the sea you're looking at ----------
function drawMap(T = viewAt()) {
  const m = BEACH.map, svg = $("mapSvg"); if (svg) svg.closest(".map-strip").hidden = !m; if (!m || !svg) return;   // no map yet for this beach: hide the strip
  const w = svg.clientWidth || 340, h = svg.clientHeight || 120, Wm = m.w ?? 3000, s = w / Wm, Hm = h / s, y0 = -Hm * (m.up ?? 0.66), px = 1 / s;
  const R = -y0 * 0.9, half = 42 * Math.PI / 180, ax = R * Math.sin(half), ay = -R * Math.cos(half);
  // North: the beach faces BEACH.faces, which is straight up here.
  const nr = (-BEACH.faces) * Math.PI / 180, cr = 13 * px, ccx = -Wm / 2 + 36 * px, ccy = y0 + 32 * px;
  const nx = Math.sin(nr), ny = -Math.cos(nr), bar = 500;   // N sits just outside the ring, the way north lies
  svg.setAttribute("viewBox", `${-Wm / 2} ${y0.toFixed(0)} ${Wm} ${Hm.toFixed(0)}`);
  // The sea in the same colours as the 3D Forecast at this time: deep blue offshore to pale aqua at the shore, greyer when rough.
  const ss = seaState(hourAt(T), streamAt(T)), water = WATER[ss ? ss[2] : 1];
  svg.innerHTML = `<defs><linearGradient id="mapSea" gradientUnits="userSpaceOnUse" x1="0" y1="${y0.toFixed(0)}" x2="0" y2="0"><stop offset="0" stop-color="${water[0]}"/><stop offset="0.6" stop-color="${water[1]}"/><stop offset="1" stop-color="${water[2]}"/></linearGradient></defs>` +
    `<rect x="${-Wm / 2}" y="${y0}" width="${Wm}" height="${Hm}" fill="url(#mapSea)"/>` +
    // The sea you're looking at: a fan out from where you stand.
    `<path d="M0 0L${(-ax).toFixed(0)} ${ay.toFixed(0)}A${R.toFixed(0)} ${R.toFixed(0)} 0 0 1 ${ax.toFixed(0)} ${ay.toFixed(0)}Z" fill="#FFFFFF" fill-opacity="0.22" stroke="#FFFFFF" stroke-width="1.6" stroke-dasharray="4 3" vector-effect="non-scaling-stroke"/>` +
    mapSwell(T, px, Wm, Hm, y0) +
    mapStreams(T, px, Wm, Hm, y0) +
    mapRace(T, px) +
    `<path d="${m.d}" fill="${C.sand}" stroke="${C.ink}" stroke-width="1" vector-effect="non-scaling-stroke" stroke-linejoin="round" fill-rule="evenodd"/>` +
    `<path d="${m.b}" fill="${C.sand}" fill-rule="evenodd"/>` +
    (m.pier ? `<path d="${m.pier}" fill="${C.ink}" stroke="${C.ink}" stroke-width="3" stroke-linejoin="round" vector-effect="non-scaling-stroke"/>` : "") +
    // Landmarks (William: piers, castles, lighthouses), each with a small symbol and its name.
    (m.lm ?? []).map(([x, y, name, kind, side]) => { const fs = 10 * px, right = x < Wm / 2 - 90 * px, sym =
        (kind === "castle" || kind === "building") ? `<rect x="${x - 5 * px}" y="${y - 5 * px}" width="${10 * px}" height="${10 * px}" fill="${C.ink}"/>`   // buildings: a simple square (William)
        : kind === "pier" ? "" : `<circle cx="${x}" cy="${y}" r="${3.5 * px}" fill="${C.ink}" stroke="#FFFFFF" stroke-width="1.2" vector-effect="non-scaling-stroke"/>`;
      // On land the name sits under the symbol (kept inside the strip); at sea, beside it.
      if (side) return sym + `<text x="${x + (side === "r" ? 8 : -8) * px}" y="${y + 3.5 * px}" font-size="${fs}" font-weight="600" fill="${C.ink}" text-anchor="${side === "r" ? "start" : "end"}">${esc(name)}</text>`;   // label to one side where names would collide
      const below = y > 0 && kind !== "pier", near = x > Wm / 2 - 45 * px ? "end" : x < -Wm / 2 + 45 * px ? "start" : "middle";
      const tx = below ? (near === "end" ? x + 8 * px : near === "start" ? x - 8 * px : x) : x + (right ? 8 : -8) * px, ty = below ? (y + 17 * px > y0 + Hm - 16 * px ? y - 9 * px : y + 17 * px) : y + 3.5 * px;
      return sym + `<text x="${tx}" y="${ty}" font-size="${fs}" font-weight="600" fill="${C.ink}" text-anchor="${below ? near : right ? "start" : "end"}">${esc(name)}</text>`; }).join("") +
    `<circle r="${6 * px}" fill="${C.ink}" stroke="#FFFFFF" stroke-width="2" vector-effect="non-scaling-stroke"/>` +
    mapIcons(T, px, ax, ay) +
    // Compass: a small ring with the north arrow.
    `<circle cx="${ccx}" cy="${ccy}" r="${cr}" fill="#FFFFFFCC" stroke="${C.ink}" stroke-width="1.2" vector-effect="non-scaling-stroke"/>` +
    `<path d="M${ccx + nx * cr * 0.8} ${ccy + ny * cr * 0.8}L${ccx - ny * cr * 0.32} ${ccy + nx * cr * 0.32}L${ccx + ny * cr * 0.32} ${ccy - nx * cr * 0.32}Z" fill="${C.ink}"/>` +
    `<text x="${ccx + nx * cr * 1.75}" y="${ccy + ny * cr * 1.75 + 4 * px}" font-size="${12 * px}" font-weight="700" fill="${C.ink}" text-anchor="middle">N</text>` +
    // Scale bar and the map credit.
    `<path d="M${ccx + 26 * px} ${ccy + 4 * px}h${bar}" stroke="#FFFFFF" stroke-width="2" vector-effect="non-scaling-stroke"/>` +
    `<text x="${ccx + 26 * px + bar / 2}" y="${ccy - 2 * px}" font-size="${10 * px}" fill="#FFFFFF" text-anchor="middle">500m</text>` +
    `<text x="${-Wm / 2 + 6 * px}" y="${y0 + Hm - 6 * px}" font-size="${8.5 * px}" fill="${C.ink}" opacity="0.75">© OpenStreetMap contributors</text>`;
}
addEventListener("resize", () => drawMap());
// Simple wind and stream icons for the map, in the 3D Forecast's style, turned to their true direction on the map
// (the map's up is the way the beach faces). Inside the fan of sea you're looking at: wind left, stream right.
// The tidal stream on the map: the 3D Forecast's arrows, in rows across the whole sea, all drifting the way it runs
// (faster as it runs faster). Drawn under the land, so they only show on the water; moved in mapStep.
function mapStreams(T, px, Wm, Hm, y0) {
  G.map = null; const st = streamAt(T); if (!BEACH.streams || !st) return "";
  const r = st.north ? -90 : 90, ux = Math.sin(r * Math.PI / 180), uy = -Math.cos(r * Math.PI / 180), nx = -uy, ny = ux;
  const v = st.v, sc = 0.3 * px, Lg = 46 + 64 * v, sh_ = 9 + 5 * v, hw = 30 + 14 * v, hl = 19 + 8 * v, tip = Lg / 2;
  const shape = [[tip, 0], [tip - hl * 1.15, -hw / 2], [tip - hl * 0.72, -sh_ / 2], [-Lg / 2, -sh_ * 0.16], [-Lg / 2, sh_ * 0.16], [tip - hl * 0.72, sh_ / 2], [tip - hl * 1.15, hw / 2]];
  const Sx = (46 + 64 * 0.6) * sc * 1.45, Sy = 44 * sc * 1.15, cy0 = y0 + Hm / 2, Dm = Math.hypot(Wm, Hm) / 2 + Sx, d = [];
  for (let j = -Math.ceil(Dm / Sy); j <= Math.ceil(Dm / Sy); j++) for (let i = -Math.ceil(Dm / Sx) - 1; i <= Math.ceil(Dm / Sx); i++) {
    const a = (i + (j % 2 ? 0.5 : 0)) * Sx, b = j * Sy, cx = ux * a + nx * b, cy = cy0 + uy * a + ny * b;
    if (cx < -Wm / 2 - Sx || cx > Wm / 2 + Sx || cy < y0 - Sx || cy > y0 + Hm + Sx) continue;
    d.push(path(shape.map(([x, y]) => [cx + (ux * x + nx * y) * sc, cy + (uy * x + ny * y) * sc]))); }
  G.map = { ux, uy, S: Sx, v: (3 + 30 * v) * px * 0.6, off: G.map?.off ?? 0 };
  // One gradient across each arrow (tail fading in, head solid), in each arrow's own frame.
  return `<defs><linearGradient id="mapStA" gradientUnits="objectBoundingBox" x1="${(0.5 - ux / 2).toFixed(2)}" y1="${(0.5 - uy / 2).toFixed(2)}" x2="${(0.5 + ux / 2).toFixed(2)}" y2="${(0.5 + uy / 2).toFixed(2)}"><stop offset="0" stop-color="${C.stream}" stop-opacity="0"/><stop offset="0.5" stop-color="${C.stream}" stop-opacity="0.75"/><stop offset="0.75" stop-color="${C.stream}"/></linearGradient></defs>` +
    `<g id="mapArrows" fill="url(#mapStA)">${d.map(x => `<path d="${x}"/>`).join("")}</g>`;
}
// The swell on the map: the 3D Forecast's soft navy shadows, square to the way the swell travels (from the forecast
// direction), spaced in step with the period, rolling in at one gap every half period, as in the 3D Forecast.
function mapSwell(T, px, Wm, Hm, y0) {
  G.mapSw = null; const hr = hourAt(T); if ((hr?.x ?? 0) < 0.1 || hr.d == null) return "";
  const per = hr.p ?? 7, hgt = Math.min(hr.x, 4), S = per * 3.4 * px, r = (hr.d + 180 - BEACH.faces) * Math.PI / 180;
  const deg = Math.atan2(-Math.cos(r), Math.sin(r)) * 180 / Math.PI, D = Math.hypot(Wm, Hm), cy0 = y0 + Hm / 2, bands = [];
  for (let i = -Math.ceil(D / 2 / S) - 1; i <= Math.ceil(D / 2 / S); i++) bands.push(`<rect x="${(i * S).toFixed(0)}" y="${(-D / 2).toFixed(0)}" width="${(S * 0.4).toFixed(0)}" height="${D.toFixed(0)}"/>`);
  G.mapSw = { S, v: S / (per * 0.5), off: G.mapSw?.off ?? 0 };
  return `<defs><filter id="mapSwB" x="-50%" y="-10%" width="200%" height="120%"><feGaussianBlur stdDeviation="${(S * 0.12).toFixed(0)} 0"/></filter></defs>` +
    `<g transform="translate(0 ${cy0.toFixed(0)}) rotate(${deg.toFixed(1)})"><g id="mapSwell" fill="${C.swell}" opacity="${(0.7 * Math.min(0.5, 0.14 + 0.1 * hgt)).toFixed(2)}" filter="url(#mapSwB)">${bands.join("")}</g></g>`;
}
// The tide race on the map: a red patch off the Bill, darker as the race gets rougher, pushed the way the stream runs
// (east of the Bill on the east-going stream, west on the west-going).
function mapRace(T, px) { const m = BEACH.map; if (!m?.race || !BEACH.race) return ""; const r = raceAt(T), lv = r?.lv ?? 0, st = r?.st;
  const cx = m.race[0] + (st ? (st.north ? -1 : 1) * 600 * Math.min(1, st.v * 2) : 0), cy = m.race[1] + 230;
  return `<ellipse cx="${cx.toFixed(0)}" cy="${cy}" rx="1100" ry="520" fill="#C0392B" fill-opacity="${[0.1, 0.25, 0.42, 0.6][lv]}" stroke="#C0392B" stroke-width="1.5" stroke-dasharray="4 3" vector-effect="non-scaling-stroke"/>` +
    `<text x="${cx.toFixed(0)}" y="${(cy + 4 * px).toFixed(0)}" font-size="${10 * px}" font-weight="700" fill="${lv >= 2 ? "#FFFFFF" : C.ink}" text-anchor="middle">${esc(BEACH.race)}</text>`; }
function mapSwStep(dt) { const M = G.mapSw; if (!M) return; if (!M.el || !M.el.isConnected) M.el = $("mapSwell"); if (!M.el) return;
  M.off = (M.off + M.v * dt) % M.S; M.el.setAttribute("transform", `translate(${M.off.toFixed(1)} 0)`); }
function mapStep(dt) { mapSwStep(dt); const M = G.map; if (!M) return; if (!M.el || !M.el.isConnected) M.el = $("mapArrows"); if (!M.el) return;
  M.off = (M.off + M.v * dt) % M.S; M.el.setAttribute("transform", `translate(${(M.ux * M.off).toFixed(1)} ${(M.uy * M.off).toFixed(1)})`); }
function mapIcons(T, px, ax, ay) {
  const hr = hourAt(T), st = streamAt(T), dir = b => { const r = (b - BEACH.faces) * Math.PI / 180; return [Math.sin(r), -Math.cos(r)]; }, out = [];
  if (hr?.from != null && hr.k != null) {   // Wind: yellow disc, navy rim, a point the way it blows
    const r = 9 * px, L = r * 2.3, [ux, uy] = dir(hr.from + 180), a = Math.atan2(uy, ux), a0 = Math.acos(r / L), cx = -ax * 0.42, cy = ay * 0.6;
    const P = t => `${(cx + r * Math.cos(t)).toFixed(1)} ${(cy + r * Math.sin(t)).toFixed(1)}`;
    out.push(`<path d="M${(cx + L * ux).toFixed(1)} ${(cy + L * uy).toFixed(1)}L${P(a + a0)}A${r} ${r} 0 1 1 ${P(a - a0)}Z" fill="${C.wind}" stroke="${C.ink}" stroke-width="2" stroke-linejoin="round" vector-effect="non-scaling-stroke"/>` +
      `<circle cx="${cx.toFixed(1)}" cy="${cy.toFixed(1)}" r="${r}" fill="${C.wind}" stroke="${C.ink}" stroke-width="2" vector-effect="non-scaling-stroke"/>`); }
  if (MAP_SW && hr?.d != null && hr.x != null) {   // Swell (William, 21 Dec): same size and shape as Wind, navy with a white rim, pointing the way the swell travels; mirrored on the right
    const r = 9 * px, L = r * 2.3, [ux, uy] = dir(hr.d + 180), a = Math.atan2(uy, ux), a0 = Math.acos(r / L), cx = ax * 0.42, cy = ay * 0.6;
    const P = t => `${(cx + r * Math.cos(t)).toFixed(1)} ${(cy + r * Math.sin(t)).toFixed(1)}`;
    out.push(`<path d="M${(cx + L * ux).toFixed(1)} ${(cy + L * uy).toFixed(1)}L${P(a + a0)}A${r} ${r} 0 1 1 ${P(a - a0)}Z" fill="${C.swell}" stroke="#FFFFFF" stroke-width="2" stroke-linejoin="round" vector-effect="non-scaling-stroke"/>` +
      `<circle cx="${cx.toFixed(1)}" cy="${cy.toFixed(1)}" r="${r}" fill="${C.swell}" stroke="#FFFFFF" stroke-width="2" vector-effect="non-scaling-stroke"/>`); }
  return out.join("");
}

// ---------- Lessons (first drafts from the brief, for William to rewrite) ----------
const LESSONS = {
  streams: ["Tidal streams", [
    ["What it is", BEACH.rule ? "The tide doesn't only rise and fall: it also moves water along the coast. At Deal the stream runs north for about six hours, from 2 hours before high water to 4 hours after, then south until 2 hours before the next high water."
      : `The tide doesn't only rise and fall: it also moves water along the coast. At ${BEACH.name} the stream runs ${LEFT}, then ${RIGHT}, turning about every six hours.${BEACH.race ? ` Off the end of the Bill it speeds up and forms ${BEACH.race}.` : ""}`],
    ["How it shows here", `Light blue arrows lie flat on the sea: left for ${LEFT}, right for ${RIGHT}. The longer and bolder they are, the faster the stream. The strip at the top says which way it flows and when it next turns."`],
    ["What to look out for", `It's strongest in the middle of each run and around strong spring tides${BEACH.rule ? ", especially going north at Deal" : ""}. That's faster than most people can swim or paddle for long. Head out against the stream first, so it brings you home. Slack water times are for calm weather: wind can move them by up to an hour, later when it blows with the stream and sooner when it blows against it.`],
    ["How it combines", "Stream against the wind, or against the swell, makes the sea short, steep and choppy."]]],
  wind: ["Wind", [
    ["What it is", "Wind pushes the surface of the sea and builds small, short waves on top of any swell."],
    ["How it shows here", "The round yellow badge gives the wind speed and gusts in knots (kn). Its arrowhead points the way the wind is blowing."],
    ["What to look out for", "An offshore wind (blowing out to sea) makes the shore look calm but blows paddleboards, kayaks, small boats and inflatables away from the beach. Swimmers are moved mostly by the tidal stream, not the wind. Read the gusts, not just the average."],
    ["How it combines", "Wind against the tidal stream makes short, steep, choppy seas. Wind with the stream smooths them."]]],
  swell: ["Swell", [
    ["What it is", "Swell is waves made by wind far away, arriving as long, regular lines."],
    ["How it shows here", `The round navy badge gives the largest waves you're likely to meet (the ${BEACH.streams ? "Met Office" : "Copernicus"} wave model's maximum wave height) and the period in seconds. Its arrowhead points the way the swell is travelling. Navy shadows on the sea show the swell lines: closer together for short periods, darker as they grow.`],
    ["What to look out for", "Waves arrive in sets, so the biggest are well above the average. A longer period carries more power and surge at the shore."],
    ["How it combines", "Swell running against the tidal stream stands up into steep, dangerous waves."]]],
  tide: ["Tide", [
    ["What it is", BEACH.bigTide ? (BEACH.key === "deal" ? "The sea rises and falls twice a day. At Deal the difference between low and high water can be more than 5 metres at strong springs." : `The sea rises and falls twice a day. At ${BEACH.name} the difference between low and high water is about 2 metres at strong springs, and the tide often has a long, uneven low water.`)
      : `The sea rises and falls twice a day, but in the Mediterranean the tide is tiny: at ${BEACH.name} high and low water are only about 10 to 20cm apart. Wind and air pressure often move the sea level more than the tide does.`],
    ["How it shows here", "The white waterline moves down the beach as the tide comes in. The strip at the bottom says if the tide is rising or falling and when it turns. At the top, the tide line shows the next day of tides, with the dot at now, and the times of the next highs and lows."],
    ["What to look out for", "The tide rises fastest in its middle hours. Know if it's rising or falling before you walk round a headland or along a beach that can be cut off."],
    ["How it combines", BEACH.bigTide ? "The tide sets where the waves break and how far the sea comes up the beach. Bigger tides (see Today's Tidal Intensity) mean stronger streams." : "With so little tide, the waterline hardly moves. Waves and wind decide what the sea is like here."]]],
};
// ---------- "What's happening now": a plain-words reading of each element for the time being shown ----------
// Written as a coach would explain it on the beach. Deal faces east: north is to your left, the land is behind you.
const BEACH_FACES = BEACH.faces;
// Rip currents: a per-beach setting. Deal's steep shingle doesn't make surf rips, so it's off here; ?rip=1 previews it.
// The nearest established surf beach, for beaches that aren't (information only, never a recommendation).
const SURF_BEACH = false;   // only official surf beaches get surf reports (William's list, to come)
const NOT_SURF = BEACH.notSurf;
const RIP_BEACH = new URLSearchParams(location.search).has("rip") || !!BEACH.rip;   // Wrightsville Beach: on (rip currents are its main hazard)
// Draft thresholds for William to check: rips run when waves push water onto a surf beach and it flows back out.
const ripRisk = hr => !RIP_BEACH || hr?.x == null ? null : hr.x >= 1 ? "likely" : hr.x >= 0.6 && (hr.p ?? 0) >= 8 ? "possible" : null;
const tideWord = T => { if (!BEACH.bigTide) return ""; const c = coefOf(T); return c == null ? "" : c < 45 ? (BEACH.streams ? " These are weak neap tides, so the streams are gentler than usual." : " These are weak neap tides, so the tide rises and falls less than usual.") : c > 85 ? (BEACH.streams ? " These are strong spring tides, so the streams run harder than usual." : " These are strong spring tides, so the tide rises and falls more than usual.") : ""; };
// Slack water times are for calm weather. Wind blowing the same way as the stream keeps the surface water moving and
// delays the turn; wind blowing against it brings the turn sooner. Up to about an hour either side (William).
const slackNote = (st, T) => { const hr = hourAt(T), k = hr?.k != null ? kmh(hr.k) : 0, c = hr?.from != null ? Math.cos((hr.from - ROT) * Math.PI / 180) : 0;
  const toN = c < -0.3, toS = c > 0.3, next = sDir(!st.north);   // toN: blowing to your left; toS: to your right
  let x = "";
  if (k >= 15 && (toN || toS)) { const along = (toN && st.north) || (toS && !st.north);
    x = ` Right now the wind is blowing ${toN ? `from the ${RIGHT}, towards the ${LEFT}` : `from the ${LEFT}, towards the ${RIGHT}`} at ${kn(k)}kn. That's ${along ? "<b>the same way as the stream</b>, so it keeps the surface water moving and slack water is likely to come <b>later</b> than shown" : `<b>against the stream</b>, so it pushes the surface water ${next} early and slack water is likely to come <b>sooner</b> than shown`}.`; }
  return `<p><b>Slack water times are a guide.</b> They're for calm weather, and wind can shift them by up to about an hour either way. Wind blowing the same way as the stream keeps it running longer and makes slack later. Wind blowing against it brings slack sooner.${x} If the water is behaving differently from the app, this is often why.</p>`; };
// Wind over tide (William): wind blowing against the tidal stream piles the water into short, steep, choppy waves.
// Shown in both the Streams and Wind pop-ups whenever the wind has a real push along the coast against a running stream.
const isWindOverTide = (hr, st) => hr?.k != null && hr.from != null && st && (() => { const wx = Math.cos((hr.from - ROT) * Math.PI / 180) * hr.k, sx = st.north ? -st.v : st.v; return wx * sx < 0 && Math.abs(wx) >= 8 && Math.abs(sx) >= 0.4; })();
// Collisions (William, 21 Dec; rulebook X3, DRAFT, preview ?collide=1): when two of wind, swell and tidal stream run into each
// other the sea gets steep, confused and breaking, and that is a red flag. Each pair counts when the two travel within 45° of
// head-on (135°+ apart) and both are strong enough to matter: wind 20km/h+ (white horses), stream at 50%+ of its top speed,
// largest waves 1m+; wind against swell needs wind 29km/h+. A weaker opposition (the old wind over tide / swell against
// stream tests) stays an amber flag. Directions here are where each one is heading.
// Warnings-only Planning Assistant (William, 21 Dec: "quick and easy to use... only warnings of potential risks", a darker
// yellow triangle with a navy "!"). PREVIEW ?pa=warn (remembered per phone; ?pa=flags returns). It uses the collision rule too.
// LIVE for all since v=158 (William, 21 Dec: "yes make it go live"); ?pa=flags shows the old flags view (remembered per phone), ?pa=warn returns.
const PA_WARN = (() => { const q = new URLSearchParams(location.search).get("pa"); try { if (q === "flags") localStorage.setItem("tc-pa", "flags"); if (q === "warn") localStorage.removeItem("tc-pa"); return localStorage.getItem("tc-pa") !== "flags"; } catch { return q !== "flags"; } })();
const COLLIDE = PA_WARN || (() => { const q = new URLSearchParams(location.search).get("collide"); try { if (q === "1") localStorage.setItem("tc-collide", "1"); if (q === "0") localStorage.removeItem("tc-collide"); return !!localStorage.getItem("tc-collide"); } catch { return q === "1"; } })();
const apart = (a, b) => Math.abs(((((a - b) % 360) + 540) % 360) - 180);
const collisions = (hr, st) => { if (!hr || hr.k == null || hr.from == null) return [];
  const w = kmh(hr.k), wTo = (hr.from + 180) % 360, sTo = st ? (BEACH.faces - 90 + (st.north ? 0 : 180) + 360) % 360 : null, swTo = hr.d != null ? (hr.d + 180) % 360 : null, x = hr.x ?? 0, out = [];
  if (st && st.v >= 0.5 && w >= 20 && apart(wTo, sTo) >= 135) out.push(["wind", "stream", `Wind against tide: ${kn(w)}kn wind blowing into the stream running ${sDir(st.north)} piles up a short, steep, breaking sea`]);
  if (st && st.v >= 0.5 && swTo != null && x >= 1 && apart(swTo, sTo) >= 135) out.push(["swell", "stream", `Swell against tide: waves up to ${metres(x)} running into the stream stand up steep and break`]);
  if (swTo != null && w >= 29 && x >= 1 && apart(wTo, swTo) >= 135) out.push(["wind", "swell", `Wind against swell: a ${kn(w)}kn wind blowing into waves up to ${metres(x)} makes them steep and dumping`]);
  return out; };
const windOverTide = T => { const hr = hourAt(T), st = streamAt(T); if (hr?.k == null || hr.from == null || !st) return "";
  // Same test as the sea state: along-shore wind of 8 knots or more against a stream at 40% or more of its top speed.
  const k = kmh(hr.k), wx = Math.cos((hr.from - ROT) * Math.PI / 180) * hr.k, sx = st.north ? -st.v : st.v, toS = wx > 0;   // wx > 0: from the north, blowing south
  if (!(wx * sx < 0 && Math.abs(wx) >= 8 && Math.abs(sx) >= 0.4)) return "";
  return `<p class="warn"><b>Wind over tide:</b> the ${kn(k)}kn wind from the ${["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][Math.round(hr.from / 45) % 8]} is blowing against the tidal stream running ${sDir(st.north)}. This makes the sea <b>short, steep and choppy</b>, often much rougher than the wind or waves alone would suggest${k >= 25 ? ", and with this much wind it can get rough quickly" : ""}. It eases when the stream turns${st.turn ? `, in about ${until(st.turn - T)}` : ""}.</p>`; };
// ---------- Tide race (Portland Bill) ----------
// William: where the stream hits the end of the Bill the sea gets very rough, worst when it meets the incoming swell or runs
// against the wind; slack water is the calmest time to pass. A rule of thumb from the Met Office stream at the race itself,
// the wind and the waves: 0 likely calmest (near slack), 1 lively, 2 rough, 3 very rough. Never a "safe" time.
const RACE_WORDS = ["likely calmest", "lively", "rough", "very rough"], RACE_BG = ["#FFFFFF", "#E8A397", "#C0392B", "#7E2219"];
const raceAt = T => { if (!BEACH.race) return null; const st = streamAt(T); if (!st) return null;
  const hr = hourAt(T), ms = st.v * VMAX, sx = st.north ? -1 : 1, r = d => d * Math.PI / 180;
  const wx = hr?.k != null && hr.from != null ? Math.cos(r(hr.from - ROT)) * hr.k : 0;   // knots along the shore, + = blowing to your right
  const wind = wx * sx < 0 && Math.abs(wx) >= 8, swell = hr?.d != null && (hr.x ?? 0) >= 1 && Math.cos(r(hr.d - ROT)) * sx < -0.25;
  const big = (hr?.k ?? 0) >= 25 || (hr?.x ?? 0) >= 2.5, base = ms < 0.5 ? 0 : ms < 1.0 ? 1 : 2;
  const lv = base ? Math.min(3, base + (wind ? 1 : 0) + (swell ? 1 : 0) + (big ? 1 : 0)) : big ? 1 : 0;
  return { lv, ms, kmh: ms * 3.6, wind, swell, big, st }; };
// The shown day every 15 minutes, and the spells at a given level.
const raceDay = T => { const k = dayKey(T), out = []; for (let t = Math.floor(T / Q) * Q - DAY; t < T + DAY; t += Q) if (dayKey(t) === k) { const r = raceAt(t); if (r) out.push([t, r.lv, r.ms]); } return out; };
const spellsBy = (pts, ok) => { const s = []; for (const p of pts) if (ok(p)) { const l = s[s.length - 1]; if (l && p[0] - l[1] <= Q) l[1] = p[0]; else s.push([p[0], p[0]]); } return s; };
const READ = {
  race(T) { const r = raceAt(T); if (!r) return ["<p>There's no stream forecast for this time.</p>"];
    const hr = hourAt(T), st = r.st, day = raceDay(T), calm = spellsBy(day, p => p[2] < 0.5), rough = spellsBy(day, p => p[1] >= 2);
    const list = s => s.map(([a, b]) => `<b>${clock(a)}</b> to <b>${clock(b + Q)}</b>`).join(", ");
    const out = [`<p>${esc(BEACH.race)} is <b>${RACE_WORDS[r.lv]}</b> at ${clock(T)}. ` + (r.ms < 0.5
      ? `The stream at the race is near <b>slack water</b>: it turns to run <b>${sDir(!st.north)}</b> in about ${until(Math.max(0, st.turn - T))}.`
      : `The stream at the race is running <b>${sDir(st.north)}</b> and is <b>${stageWord(st, T)}</b> in the forecast model. It turns in about ${until(st.turn - T)}.`) + `</p>`,
      `<p>Where the tidal stream sweeps round the end of the Bill it runs over a shallow, uneven ridge on the seabed (Portland Ledge), and the water piles up into steep, breaking, confused waves. The race is roughest when the stream runs hard, and much worse when it runs <b>against the wind</b> or <b>against the swell</b>. It's likely calmest around <b>slack water</b>, when the stream turns.</p>`];
    if (r.wind) out.push(`<p class="warn"><b>Wind over tide:</b> the ${KN(hr.k)}kn wind is blowing against the stream, which makes the race much steeper and more broken.</p>`);
    if (r.swell) out.push(`<p class="warn"><b>Swell against the stream:</b> waves up to ${metres(hr.x)} are running into the stream, so they stand up and break in the race.</p>`);
    if (r.big && !r.wind && !r.swell) out.push(`<p class="warn"><b>A big sea:</b> strong wind or big waves make the race rougher at any state of the stream.</p>`);
    out.push(`<h3>${dayWord(T)} race</h3><p>Likely calmest (slack water at the race): ${calm.length ? list(calm) : "no slack spell in the forecast"}.${calm.length && day.some(p => p[2] < 0.5 && p[1] > 0) ? " With today's wind and waves, even slack water is likely to be lively." : ""}<br>Likely roughest: ${rough.length ? list(rough) : "no spell rated rough"}.</p>`,
      `<p>These are spells when the model's stream at the race is at its slowest. Slack water off the Bill is short, because the stream turns quickly, and the weather can move it by an hour or more.</p>`,
      `<h3>How this compares with passage guides</h3><p>Passage guides time the race from high water at Dover. They give the stream off the Bill turning <b>east about 4½ to 5 hours after high water Dover</b> and <b>west from about 1 hour before high water Dover</b>. When we checked this forecast model at the race against them (19 to 21 Dec 2026), its turns agreed to within about <b>30 minutes</b>.</p>`,
      `<p class="warn"><b>The strength doesn't agree.</b> On the days we checked, the model's stream at the race was much weaker than guides report at strong springs, and the race itself runs harder still. The model's 1.5km grid smooths the race out, so the times are a guide, its strength is not.</p>`,
      `<h3>It varies</h3><p>Slack times are for calm weather. Guides say they shift by about 15 to 30 minutes in settled weather, and by an hour or more in strong winds. The race moves with the stream, east of the Bill on the east-going stream and west of it on the west-going stream, and can reach several kilometres out to sea. The inshore passage between the race and the Bill is narrow and its streams are hard to predict; guides warn against it at strong springs and in strong wind or swell.</p>`,
      `<p>This is a rule of thumb from a forecast model, not a passage plan. Compare it with the Admiralty tidal stream atlas or a pilot book, and look at the sea yourself. In an emergency call <b>999</b> or <b>VHF channel 16</b> and ask for the <b>Coastguard</b>.</p>`,
      `<p class="draft">Guidance checked against <a href="https://www.eoceanic.com/sailing/routes/51/rounding_portland_bill_by_the_'inner_passage'/" rel="noopener">eOceanic</a>, <a href="https://montymariner.co.uk/tide-stream-charts/inshore-of-portland-race/" rel="noopener">Monty Mariner</a> and <a href="https://www.pbo.co.uk/seamanship/off-track-trouble-off-portland-bill-61378" rel="noopener">PBO</a>. Draft wording for the beta.</p>`);
    return out; },
  rip(T) { const hr = hourAt(T), r = ripRisk(hr); return [
    `<p>Rip currents are ${r ? `<b>${r}</b>` : "possible"} with waves of up to <b>${hr?.x != null ? metres(hr.x) : "–"}</b>${hr?.p != null ? ` and a <b>${Math.round(hr.p)}s</b> period` : ""}. Waves push water up the beach, and it flows back out to sea in narrow, fast channels: rips. They can carry people and boards out beyond the breaking waves in seconds, even in shallow water.</p>`,
    `<h3>How to spot one</h3><p>Look for a darker, calmer-looking channel between the breaking waves, where fewer waves break. Sometimes there's foam, seaweed or sandy water drifting out to sea. Rips are often strongest around low tide, and next to groynes, piers and rocks.</p>`,
    `<h3>If you're caught in one</h3><p>Don't fight it by heading straight back to the beach. If you're on a board, stay with it. <b>Float to live</b>: lean back, keep calm and get your breath back. Then move parallel to the beach until you're out of it, and head back in. Raise your hand and shout for help.</p>`,
    `<p>${BEACH.zone.startsWith("America/") ? "Lifeguards fly warning flags at their stands." : "Lifeguards mark the areas they watch with red and yellow flags."} In an emergency ${SOS}.</p>`]; },
  streams(T) { const st = streamAt(T); if (!st) return ["<p>There's no stream forecast for this time.</p>"];
    const dir = sDir(st.north), other = sDir(!st.north), side = st.north ? "left" : "right", soon = st.turn - T, stg = streamStage(st, T);
    const phase = [soon < slackHalf(T) ? `It's <b>slack water</b>, the slowest part of the cycle: the stream is turning, and in about ${until(soon)} it will start running ${other}.`
        : `It's <b>slack water</b>, the slowest part of the cycle: the stream has just turned and is starting to run ${dir}. It turns again in about ${until(soon)}.`,
      `It's <b>speeding up</b>: it turned at slack water not long ago and is getting stronger. It turns to run ${other} in about ${until(soon)}.`,
      `It's <b>at max speed</b>, in the middle of its run between two slack waters. It turns to run ${other} in about ${until(soon)}.`,
      `It's <b>slowing down</b> towards slack water. It turns to run ${other} in about ${until(soon)}.`][stg];
    return [`<p>The tidal stream is flowing <b>${dir}</b>, to your ${side} as you look out to sea.</p>`,
      `<p>${phase}${tideWord(T)}</p>`,
      windOverTide(T),
      slackNote(st, T),
      `<p>Every tide the stream goes through the same cycle: <b>slack water</b> (slowest), <b>speeding up</b>, <b>max speed</b>, <b>slowing down</b>, then slack water again as it turns and runs the other way. Slack water is short on strong springs, sometimes just 5 minutes, and lasts longer on weak neaps, sometimes around 45 minutes.</p>`,
      `<p><b>Tip:</b> the stream is usually weaker in the shallow water close to the shore, and stronger further out in deeper water.</p>`,
      `<p>Anything floating, including you, drifts ${dir} with it. ${st.v >= 0.5 ? "When it runs this hard it's hard to make headway against, whether you're swimming or paddling, so start up-stream of where you want to finish, and stay close to the shore." : "Right now most people can make headway against it, but you'll still drift if you stop."}</p>`]; },
  wind(T) { const hr = hourAt(T); if (hr?.k == null) return ["<p>There's no wind forecast for this time.</p>"];
    const k = kmh(hr.k), g = hr.g != null ? kmh(hr.g) : null, word = k < 12 ? "light" : k < 29 ? "moderate" : k < 39 ? "fresh" : k < 50 ? "strong" : "gale force";
    const from = hr.from ?? 0, off = Math.abs(((from - BEACH_FACES + 540) % 360) - 180);   // 0 = straight onshore, 180 = straight offshore
    const pts = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"], name = pts[Math.round(from / 45) % 8];
    const out = [`<p>The wind is <b>${word}</b> from the <b>${name}</b>, averaging <b>${KN(hr.k)}kn</b> (${k}km/h, Force ${bft(hr.k)})${g != null && g > k ? ` with gusts up to <b>${KN(hr.g)}kn</b> (${g}km/h, Force ${bft(hr.g)})` : ""}.${g != null && g - k >= 15 ? " Gusts that much stronger than the average can catch you out, especially on a paddleboard or in a kayak." : ""}</p>`];
    if (off <= 50) out.push(`<p>It's <b>onshore</b>: blowing from the sea onto the beach. It builds short, choppy waves and makes the sea messier, but it pushes anything floating back towards the shore. Getting in and out through the waves can be harder.</p>`);
    else if (off >= 112) out.push(`<p>It's <b>${off < 150 ? "cross-offshore" : "offshore"}</b>: blowing from the land out to sea${off < 150 ? " at an angle" : ""}. The water near the beach is flatter, and it gets choppier and windier further out. For anything that catches the wind, such as paddleboards, kayaks, small boats and inflatables, this is the wind to be most careful of: it pushes them away from the shore. Inflatables are especially easy to lose this way. A swimmer in the water is moved far more by the tidal stream than by the wind.</p>`);
    else { const st = streamAt(T), toSouth = Math.cos((from - ROT) * Math.PI / 180) > 0, against = st && st.v >= 0.3 && st.north === toSouth;   // toSouth: towards your right
      const side = b => pts[Math.round((((b % 360) + 360) % 360) / 45) % 8];
      out.push(`<p>It's <b>cross-shore</b>: blowing along the beach, so it pushes boards, kayaks, boats and inflatables sideways ${toSouth ? `to the ${side(BEACH.faces + 90)} (your right)` : `to the ${side(BEACH.faces - 90)} (your left)`}, and makes the sea choppier.${BEACH.streams ? " In the water, the tidal stream moves you far more than the wind." : " There's almost no tidal stream here, but a strong wind that keeps blowing can set up a current along the shore."}` +
        (against ? "" : st && st.v >= 0.3 ? " Right now it's blowing the same way as the tidal stream, so anything on the surface is carried along faster." : "") + `</p>`); }
    const wt = windOverTide(T); if (wt) out.push(wt);
    return out; },
  swell(T) { const hr = hourAt(T); if (hr?.x == null) return ["<p>There's no wave forecast for this time.</p>"];
    const typ = hr.hs ?? hr.x / 1.8, p = hr.p != null ? Math.round(hr.p) : null;
    const out = [`<p>The Swell badge reads <b>${metres(hr.x)}${p != null ? " @" + p + "s" : ""}</b>: the largest waves you're likely to meet are up to <b>${metres(hr.x)}</b> high${p != null ? `, and a wave arrives every <b>${p} seconds</b> (the period)` : ""}. ${SW2 ? "The arrowhead points the way the swell is travelling." : ""}</p>`, `<p>Most waves are around <b>${metres(typ)}</b>, but every so often a bigger one comes through, up to <b>${metres(hr.x)}</b>. Plan for the biggest, not the average.</p>`];
    if (p != null) { const L = Math.round(1.56 * p * p), x6 = Math.round(p / 6 * 10) / 10;
      out.push(`<h3>The period: ${p}s</h3><p>The period is the time between one wave and the next passing the same spot. It's easy to forget, but it matters as much as the height.</p>`,
        `<p>${p < 7 ? "That's <b>short</b>. These waves were made by wind nearby: close together, steep and choppy, with less power in each one but little time to recover between them."
          : p <= 10 ? "That's a <b>medium</b> period: fairly organised waves with a moderate amount of power."
          : "That's <b>long</b>: groundswell made by storms far away. It arrives in tidy sets with long, calm-looking lulls in between, and lots of power."}</p>`,
        `<p>Out in deep water, waves with a ${p}s period are about <b>${L}m</b> apart. The swell travels at about <b>${Math.round(0.78 * p * 3.6)}km/h</b>, and slows down as the water gets shallower closer to the shore. The longer the period, the deeper the water each wave moves and the more power it carries: ${p >= 8 ? `a ${p}s wave carries about <b>${x6}×</b> the power of a 6s wave of the same height.` : `a 12s wave carries about twice the power of a 6s wave of the same height.`}</p>`,
        `<p>So at the shore, a longer period means waves that <b>feel bigger than their height</b>: they break harder, surge further up the beach and pull back more strongly, ${BEACH.shore ? `especially on ${BEACH.shore}` : "and the bigger they are the more this shows"}. ${p >= 10 ? "A lull between sets can make the sea look calmer than it is." : "A short period means the next wave arrives quickly, so there's little time between them to get in, get out or recover."}</p>`); }
    const st = streamAt(T); if (hr.d != null && st && st.v >= 0.4) { const swToSouth = Math.cos((hr.d - ROT) * Math.PI / 180) > 0.25, swToNorth = Math.cos((hr.d - ROT) * Math.PI / 180) < -0.25;
      if ((swToSouth && st.north) || (swToNorth && !st.north)) out.push(`<p>The waves are running <b>against the tidal stream</b>, which makes them steeper and quicker to break.</p>`); }
    return out; },
  tide(T) { const td = tideAt(T), now = levelAt(T); if (!td) return ["<p>There's no tide forecast for this time.</p>"];
    const dh = now != null && td.next.h != null ? Math.abs(td.next.h - now) : null, hi = td.rising;
    if (!BEACH.bigTide) return [`<p>The tide is <b>${hi ? "rising" : "falling"}</b>. ${hi ? "High" : "Low"} tide is at <b>${clock(td.next.t)}</b>, in ${until(td.next.t - T)}${dh != null ? `, and the sea will ${hi ? "rise" : "fall"} about <b>${Math.max(1, Math.round(dh * 100))}cm</b> by then` : ""}.</p>`,
      now != null ? `<p>The sea is <b>${cmMean(now)}</b> compared with its average level over the next few days.</p>` : "",
      `<p>The Mediterranean has a very small tide: here high and low water are only about 10 to 20cm apart, so the waterline hardly moves. The tide waves that sweep the Atlantic barely get in through the narrow Strait of Gibraltar.</p>`,
      `<p>The weather often moves the sea more than the tide. Low air pressure lets the sea rise (about 1cm for every 1mb), and a strong onshore wind piles water against the coast. The sea levels in this app, from the Copernicus Mediterranean model, already include both.</p>`].filter(Boolean);
    return [`<p>The tide is <b>${hi ? "rising" : "falling"}</b>. ${hi ? "High" : "Low"} tide is at <b>${clock(td.next.t)}</b>, in ${until(td.next.t - T)}${dh != null ? `, and the sea will ${hi ? "rise" : "fall"} another <b>${dh.toFixed(1)}m</b> by then` : ""}.</p>`,
      now != null ? `<p>The water is <b>${aboveCD(now)}</b> above chart datum (the level of the lowest tides). ${hi ? `As it rises, the beach gets narrower and the waves break closer to the top of the ${BEACH.shore ? (BEACH.shoreK > 1.2 ? "rocks" : "shingle") : "beach"}, so keep an eye on your things and your way out.` : "As it falls, more beach and any sandbanks appear, and the waves break further out."}</p>` : "",
      `<p>${tideWord(T).trim() || "The tides are about average size today."}</p>`].filter(Boolean); }
};
const NAMES = { race: BEACH.race ?? "Tide race", rip: "Rip currents", streams: "Tidal streams", wind: "Wind", swell: "Swell", tide: "Tide" };
// The four header facts (top right) get the same kind of reading, for today and now.
const FACT_KEY = { "Water Temp": "water", "UV Index": "uv", "Air Pressure": "pressure", "Visibility": "vis" };
const FACT_NAMES = { water: "Water temperature", uv: "UV index", pressure: "Air pressure", vis: "Visibility" };
const todayHours = () => { const now = Date.now(); return (D?.hours ?? []).filter(h => dayKey(h.t) === dayKey(now)); };
const FACT_READ = {
  water() { const v = todayHours().map(h => h.sea).filter(x => x != null); if (!v.length) return ["<p>There's no water temperature forecast for today.</p>"];
    const c = Math.min(...v), r = Math.round(c);
    const band = c < 6 ? ["<b>very cold</b>", "Even people used to winter sea keep their time in the water short at this temperature, and a fall in from a board or kayak is serious. Cold water shock and losing the use of your hands come quickly."]
      : c < 11 ? ["<b>cold</b>", "This is winter water. Your body reacts to it within seconds, even if you're in the sea all year."]
      : c < 15 ? ["<b>cool</b>", "It still takes your breath away when you get in, and you'll cool down faster than you think if you stay in long."]
      : c < 18 ? ["<b>fresh</b>", "Comfortable for many people, but a wetsuit still helps if you'll be in or on the water for long."]
      : ["<b>mild</b>", "This is about as warm as the sea gets here. You can stay in longer, but you still lose heat in the water."];
    return [`<p>The sea is about <b>${r}°C</b> today at its coldest, which is ${band[0]}. ${band[1]}</p>`,
      `<p>For the first minute in cold water you'll gasp and breathe fast: that's <b>cold water shock</b>. Get in slowly, and let your breathing settle before you swim or climb back on. If you fall in unexpectedly, float on your back for a minute until it passes.</p>`,
      c < 15 ? `<p>${c < 11 ? "Gloves, boots and a hat make a real difference. " : ""}Dress for falling in, not just for the air. Keep time in the water short, get out before you feel numb, and get warm straight away. You can keep getting colder for a while after you get out (the <b>afterdrop</b>), so have warm layers and a hot drink ready.</p>` : "",
      `<p class="draft">This is the forecast for the sea off ${BEACH.name}, which can differ from the shallow water near the beach by a degree or so.</p>`].filter(Boolean); },
  uv() { const v = todayHours().map(h => h.uv).filter(x => x != null); if (!v.length) return ["<p>There's no UV forecast for today.</p>"];
    const u = Math.max(...v), shown = u > 0 && u < 0.95 ? u.toFixed(1) : Math.round(u);
    const pk = todayHours().reduce((a, h) => h.uv != null && (a == null || h.uv > a.uv) ? h : a, null);
    const band = u < 3 ? ["<b>low</b>", "You don't need sun protection today."]
      : u < 6 ? ["<b>moderate</b>", "Use sun cream on your face, neck and the backs of your shoulders, and wear sunglasses on the beach."]
      : u < 8 ? ["<b>high</b>", "You'll burn in well under an hour. Use water-resistant sun cream, cover up with a top and hat, and find some shade on the beach."]
      : ["<b>very high</b>", "You can burn in 15 to 20 minutes. Cover up, use water-resistant sun cream often, and avoid the middle of the day."];
    return [`<p>The UV index peaks at <b>${shown}</b> today${pk && u >= 1 ? `, around <b>${clock(pk.t)}</b>` : ""}, which is ${band[0]}. ${band[1]}</p>`,
      `<p>Water and wet sand reflect sunlight, so you get more UV in the sea than on land, and water washes sun cream off. ${u < 3 ? "Low sun can still dazzle you on the water, so it's worth knowing where your landmarks are before you head out." : "Put more on after you've been in the water, and keep an eye on children."}</p>`]; },
  pressure() { const hn = hourAt(Date.now()); if (hn?.hpa == null) return ["<p>There's no air pressure forecast for now.</p>"];
    const p = hn.hpa, ahead = hourAt(Date.now() + 6 * HOUR)?.hpa, d = ahead != null ? ahead - p : null;
    const band = p < 990 ? "<b>very low</b>: a deep area of low pressure, which usually brings strong winds and rough seas"
      : p < 1005 ? "<b>low</b>: unsettled weather, often windy and wet"
      : p < 1022 ? "<b>about average</b>"
      : "<b>high</b>: settled weather, often light winds and calm seas";
    const out = [`<p>The air pressure is <b>${Math.round(p)}mb</b>, which is ${band}. Average at sea level is about 1013mb.</p>`];
    if (d != null) out.push(`<p>Over the next 6 hours it's ${Math.abs(d) < 1.5 ? "<b>steady</b>, so the weather shouldn't change much" : d < 0 ? `<b>falling</b> by ${Math.round(-d)}mb, ${d <= -6 ? "which is fast: expect the wind to pick up and the sea to get rougher" : "so the weather may turn more unsettled and windier"}` : `<b>rising</b> by ${Math.round(d)}mb, so the weather should settle${d >= 6 ? ", though a fast rise can bring a blustery spell first" : ""}`}.</p>`);
    out.push(`<p>Pressure also moves the sea itself. Each 1mb below average lets the sea rise about 1cm higher than the normal tide, so ${p < 1003 ? `today the sea may be around <b>${Math.round(1013 - p)}cm higher</b> than ${BEACH.bigTide ? "the tide tables say" : "usual"}. With strong onshore wind this can add up to a storm surge.` : p > 1023 ? `today it may be around <b>${Math.round(p - 1013)}cm lower</b> than ${BEACH.bigTide ? "the tide tables say" : "usual"}.` : "today the difference is small."} The ${BEACH.streams ? "Met Office" : "Copernicus"} sea levels in this app already allow for it.</p>`);
    return out; },
  vis() { const hn = hourAt(Date.now()); if (hn?.vis == null) return ["<p>There's no visibility forecast for now.</p>"];
    const km = hn.vis / 1000, shown = km >= 10 ? Math.round(km) : km.toFixed(1);
    const band = km < 1 ? ["<b>fog</b>", "Boats can't see you and you can lose sight of the shore very quickly. Even close to the beach it's very hard to see or be seen."]
      : km < 4 ? ["<b>poor</b>", "It's hard to see landmarks, and hard for boats and people on the shore to see you. Stay close in and somewhere you're easy to find."]
      : km < 10 ? ["<b>moderate</b>", "You'll see the coast clearly, but things further out are hazy."]
      : ["<b>good</b>", "You can see a long way, which makes it easier to pick landmarks and spot boats."];
    return [`<p>Visibility is about <b>${shown}km</b> right now, which is ${band[0]}. ${band[1]}</p>`,
      `<p>From a boat, a head in the water or a low kayak is hard to spot even on a clear day. Bright colours, a bright hat or a tow float make you much easier to see, and tell someone on the shore where you're going.</p>`]; },
};
// ---------- Flood Tide warning (William, 23 Dec 2026; rulebook T5) ----------
// When the phone is in a bay or by cliffs, or a location like that is selected, and the tide there is rising, a gentle red screen says "Warning Flood Tide"; X or OK closes it.
// LIVE for all since v=174 (William, 23 Dec); ?flood=0 turns it off (remembered per phone), ?flood=1 back on; ?at=51.165,1.4015 pretends the phone is there.
// Places: flood/ (see its README). The location is compared with them on the phone; only in one of them is a spot rounded to about
// 1.5km used to ask the Met Office model for the tide there. A web app can only do any of this while it's open on the screen.
const FLOOD = (() => { const q = new URLSearchParams(location.search).get("flood"); try { if (q === "0") localStorage.setItem("tc-flood", "0"); if (q === "1") localStorage.removeItem("tc-flood"); return localStorage.getItem("tc-flood") !== "0"; } catch { return q !== "0"; } })();
const floodTiles = {}, floodTile = k => (floodTiles[k] ??= fetch(`flood/${k}.json?v=3`).then(r => (r.ok ? r.json() : r.status === 404 ? [] : Promise.reject(r.status))).catch(e => { delete floodTiles[k]; throw e; }));
// In a place = up to 600m out from its high water line (the sands bared at low tide) or 100m inland, plus up to 100m if the phone is unsure.
async function inFloodPlace(lat, lon, acc) {
  const keys = new Set([-0.01, 0.01].flatMap(a => [-0.015, 0.015].map(o => Math.floor((lat + a) * 2) + "_" + Math.floor((lon + o) * 2))));
  const lines = (await Promise.all([...keys].map(floodTile))).flat(), kx = 11.132 * Math.cos(lat * Math.PI / 180), ky = 11.132;
  let best = Infinity, off = 0, sea = false;
  for (const l of lines) { let y = l[0], x = l[1], ax = (x - lon * 1e4) * kx, ay = (y - lat * 1e4) * ky;
    for (let i = 2; i < l.length; i += 2) { y += l[i]; x += l[i + 1]; const bx = (x - lon * 1e4) * kx, by = (y - lat * 1e4) * ky, dx = bx - ax, dy = by - ay, n = Math.hypot(dx, dy) || 1;
      const f = Math.max(0, Math.min(1, -(ax * dx + ay * dy) / (n * n))), d = Math.hypot(ax + f * dx, ay + f * dy), side = (dy * ax - dx * ay) / n;   // side > 0 = to the left of the line, the sea
      // At a corner two pieces are equally near: the one the phone is more squarely beside says which side it's on.
      if (d < best - 0.5 || (d < best + 0.5 && Math.abs(side) > off)) { best = Math.min(best, d); off = Math.abs(side); sea = side > 0; }
      ax = bx; ay = by; } }
  return best <= (sea ? 600 : 100) + Math.min(100, acc || 0); }
// The tide there: Met Office sea level every 15 minutes at the nearest sea cell. The warning starts at low water, not before (William).
const floodLevel = async (lat, lon, t) => { const n = 4096 * 256, X = (lon + 180) / 360 * n, Y = (1 - Math.asinh(Math.tan(lat * Math.PI / 180)) / Math.PI) / 2 * n;
  const r = await fetch("https://wmts.marine.copernicus.eu/teroWmts?SERVICE=WMTS&VERSION=1.0.0&REQUEST=GetFeatureInfo&LAYER=NWSHELF_ANALYSISFORECAST_PHY_004_013/cmems_mod_nws_phy-ssh_anfc_1.5km-2D_PT15M-i_202511/zos&STYLE=&TILEMATRIXSET=EPSG:3857&TILEMATRIX=12"
    + `&TILEROW=${Math.floor(Y / 256)}&TILECOL=${Math.floor(X / 256)}&I=${Math.floor(X % 256)}&J=${Math.floor(Y % 256)}&INFOFORMAT=application/json&TIME=${new Date(t).toISOString().slice(0, 19)}Z`);
  if (!r.ok) throw Error("tide " + r.status); const v = (await r.json()).features?.[0]?.properties?.value; return typeof v === "number" && isFinite(v) ? v : null; };
async function floodRising(lat, lon) {
  const DY = 0.0135, DX = 0.0303, la = Math.round(lat / DY) * DY, lo = Math.round(lon / DX) * DX, Q = HOUR / 4, now = Math.round(Date.now() / Q) * Q;
  for (let ring = 0; ring <= 3; ring++) { const c = [];
    for (let i = -ring; i <= ring; i++) for (let j = -ring; j <= ring; j++) if (Math.max(Math.abs(i), Math.abs(j)) === ring) c.push([la + i * DY, lo + j * DX, i * i + j * j]);
    const got = await Promise.all(c.map(p => floodLevel(p[0], p[1], now))), k = c.map((p, i) => i).filter(i => got[i] != null).sort((a, b) => c[a][2] - c[b][2])[0];
    if (k == null) continue;
    const [a, d] = await Promise.all([now - Q, now + Q].map(t => floodLevel(c[k][0], c[k][1], t))), b = got[k];
    // Which way the sea level is going this minute, from a curve through the three readings around it (so low water isn't rounded to 15 minutes).
    return a != null && d != null && (d - a) / 2 + (Date.now() - now) / Q * (a - 2 * b + d) > 0; }
  return false; }
let floodPos = null, floodBusy = false, floodAt = 0, floodNow = null; const floodShut = [];   // floodShut: where and when it was closed, so the same tide doesn't warn twice in one place
const floodText = $("floodText").textContent;
async function floodCheck() {
  if (!FLOOD || floodBusy || document.hidden || !$("disclaimer").hidden || !$("flood").hidden || Date.now() - floodAt < 60000) return;
  // Where the phone is, then the location selected in the app (William, 23 Dec: selecting a cut-off location warns too).
  const spots = [...(floodPos ? [[...floodPos, null]] : []), [SPOT.lat, SPOT.lon, 0, BEACH.name]];
  floodBusy = true; let again = false;
  try { for (const [lat, lon, acc, name] of spots) {
      if (floodShut.some(f => Date.now() - f.t < 6.5 * HOUR && Math.hypot((lat - f.lat) * 111, (lon - f.lon) * 111 * Math.cos(lat * Math.PI / 180)) < 1)) continue;
      if (!(await inFloodPlace(lat, lon, acc) && await floodRising(lat, lon))) continue;
      floodShut.push(floodNow = { lat, lon, t: Date.now() });
      $("floodText").textContent = name ? floodText.replace("on this beach", "at " + name) : floodText;
      $("flood").hidden = false; $("flood").focus(); break; }
    floodAt = Date.now(); again = floodPos && spots.length === 1; }   // the phone's position came in meanwhile
  catch (e) { console.warn("flood", e); }   // no signal: tried again within a minute
  finally { floodBusy = false; }
  if (again) { floodAt = 0; floodCheck(); } }
let floodWatch = null;
function floodStart() { if (!FLOOD || floodWatch != null || !$("disclaimer").hidden) return;
  const at = new URLSearchParams(location.search).get("at")?.split(",").map(Number);
  if (at?.length === 2 && at.every(isFinite)) { floodPos = [...at, 10]; floodWatch = -1; return floodCheck(); }
  floodCheck();   // the selected location, without waiting for the phone's own
  floodWatch = navigator.geolocation?.watchPosition(p => { if (!floodPos) floodAt = 0; floodPos = [p.coords.latitude, p.coords.longitude, p.coords.accuracy]; floodCheck(); }, () => { floodPos = null; }, { enableHighAccuracy: true, maximumAge: 30000 }) ?? null; }
for (const id of ["floodX", "floodOk"]) $(id).addEventListener("click", () => { $("flood").hidden = true; if (floodNow) floodNow.t = Date.now(); });
if (FLOOD) { $("floodNote").hidden = false; setInterval(floodCheck, 60000); document.addEventListener("visibilitychange", floodCheck); }
// ---------- Planning Assistant (draft rules for William to check: safety-critical) ----------
// Pick an activity; each hour is rated from the wind (and which way it blows against the beach), waves, tidal stream,
// visibility and daylight. Level 0 = easier, 1 = moderate, 2 = challenging conditions; -1 = a note that doesn't change the rating.
// Walking (William, 20 Dec): LIVE for all (rulebook T4, V5, E6, E7, E8); ?walk=0 hides it.
const WALK = new URLSearchParams(location.search).get("walk") !== "0";
// Fishing (William, 20 Dec): LIVE for all (rulebook "Fishing"); ?fish=0 hides it.
const FISH = new URLSearchParams(location.search).get("fish") !== "0";
const ACTS_ALL = { ...(BEACH.race ? { boat: "Boating" } : {}), swim: "Swimming", sup: "Paddleboarding", kayak: "Kayaking", sail: "Dinghy sailing", dive: "Diving", ...(WALK ? { walk: "Walking" } : {}), ...(FISH ? { fish: "Fishing" } : {}), surf: "Surfing" };
// A beach can list only the activities it's used for (BEACH.acts), in that order; otherwise all of them.
const ACTS = BEACH.acts ? Object.fromEntries([...BEACH.acts, ...(WALK ? ["walk"] : []), ...(FISH ? ["fish"] : [])].map(k => [k, ACTS_ALL[k]])) : ACTS_ALL;   // Surfing last: it only works at some beaches
const VERDICT = ["Easier", "Moderate", "Challenging"];   // describes the conditions, never a go / no-go (William's rule)
let act = localStorage.getItem("tc-act") || "swim"; if (!ACTS[act]) act = Object.keys(ACTS)[0];
// A tide race beach opens on Boating the first time (William: Portland Bill is for boaters above all).
if (BEACH.race) { try { if (!localStorage.getItem("tc-race-seen")) { act = "boat"; localStorage.setItem("tc-race-seen", "1"); } } catch {} }
function planAt(a, T) {
  const hr = hourAt(T); if (!hr || hr.k == null) return null;
  const k = kmh(hr.k), g = hr.g != null ? kmh(hr.g) : k, from = hr.from ?? 0, off = Math.abs(((from - BEACH_FACES + 540) % 360) - 180);
  // From the land side, even at an angle (cross-offshore), the beach is sheltered and the water close in stays flat.
  const rel = off <= 50 ? "onshore" : off >= 112 ? "offshore" : "cross-shore", W = `${off >= 112 && off < 150 ? "cross-offshore" : rel} wind ${kn(k)}${kn(g) > kn(k) ? "-" + kn(g) : ""}kn`;
  const st = streamAt(T), sk = st ? sKmh(st) : null, sdir = st ? sDir(st.north) : "";
  // pw: strong or powerful but not dangerous in itself (William, 21 Dec): Risk Awareness lists it with an i, not a warning.
  const x = hr.x, P = [], add = (lv, txt, pw) => P.push(pw ? [lv, txt, 1] : [lv, txt]);
  const band = (v, a1, a2) => v < a1 ? 0 : v < a2 ? 1 : 2;
  const wvt = isWindOverTide(hr, st);   // same test as the sea state and the pop-ups
  // William (21 Dec, preview ?collide=1): cross-shore wind and a stream running along the shore aren't dangerous in themselves:
  // when gentle they're an i (information), not a green flag. Strong ones keep their amber or red flag.
  const inf = l => (COLLIDE && l === 0 ? -1 : l), cross = rel === "cross-shore";
  const hits = COLLIDE && a !== "walk" && a !== "fish" ? collisions(hr, st).filter(h => !(a === "boat" && BEACH.race && h[1] === "stream")) : [];   // at a race the race line already names them
  const stg = st ? streamStage(st, T) : null, S = sk == null ? null : stg === 0 ? "slack water" : `stream ${sdir}, ${STAGE[stg]}`;
  // Entry and exit (William, 20 Dec): a key part of the rating, and mostly down to the swell. Waves break harder at the shore
  // the longer their period, and harder on a steep shingle beach (they dump) or rocky ledges. ENTRY = [easier below, challenging from]
  // for each activity, in metres of the largest waves after those effects.
  // Raised 21 Dec 2026 (William: no warnings in gentle conditions); was swim 0.5/1.0, sup 0.3/0.6, kayak and sail 0.4/0.8, dive 0.3/0.6, surf 1.2/2.0.
  const ENTRY = { swim: [1.0, 1.6], sup: [0.9, 1.3], kayak: [0.9, 1.4], sail: [0.9, 1.4], dive: [0.9, 1.3], surf: [1.5, 2.5] };
  if (x != null && ENTRY[a]) { const p = hr.p ?? 6, shore = BEACH.shoreK ?? 1;
    const e = x * (p >= 10 ? 1.3 : p >= 8 ? 1.15 : 1) * shore, l = band(e, ...ENTRY[a]), how = a === "swim" || a === "dive" ? "getting in and out" : "launching and landing";
    add(l, l === 0 ? `Entry and exit: small waves at the shore (up to ${metres(x)})` : `Waves up to ${metres(x)}${hr.p != null && p >= 8 ? ` with ${[8, 11, 18].includes(Math.round(p)) ? "an" : "a"} ${Math.round(p)}s period` : ""}: ${l === 1 ? "harder" : "difficult"} ${how}${BEACH.shoreWarn ?? ""}`); }
  if (a === "swim") {
    // In the water the wind barely moves you (the stream does); it changes the sea state.
    // Offshore wind keeps the water by the beach flat (William): easier for swimming; only a very strong one is a note of caution.
    if (rel === "offshore") add(k < 50 ? 0 : 1, k < 50 ? `${W[0].toUpperCase() + W.slice(1)}: the water by the beach stays flat` : `Strong ${W}: flat by the beach, rough further out`);
    else if (rel === "onshore") { const l = band(k, 20, 32); add(l, l ? `Choppy: ${W}` : `Light ${W}`); }
    else { const l = band(k, 25, 38); add(inf(l), l ? `${W[0].toUpperCase() + W.slice(1)}: a choppier sea` : `Light ${W}`); }
    if (x != null && x >= 1.2) add(band(x, 1.5, 2.2) || 1, `Waves up to ${metres(x)}: a rough sea to swim in`);   // out in the water; getting in and out is rated above
    if (S) { const l = band(sk, 1.5, 2.8); add(st.v < 0.15 ? l : inf(l), l ? `${S[0].toUpperCase() + S.slice(1)}: it carries you along the beach` : S[0].toUpperCase() + S.slice(1), true); }
  } else if (a === "sup") {
    if (rel === "offshore") { const l = band(k, 10, 18); add(l, l ? `${W[0].toUpperCase() + W.slice(1)}: it blows you out to sea and is hard to paddle back against` : `Light offshore wind ${kn(k)}kn`); }
    else if (rel === "onshore") { const l = band(k, 15, 25); add(l, l ? `${W[0].toUpperCase() + W.slice(1)}: choppy and hard work` : `Light ${W}`); }
    else { const l = band(k, 15, 25); add(inf(l), l ? `${W[0].toUpperCase() + W.slice(1)}: it pushes you along the beach` : `Light ${W}`); }
    if (g >= 30 || (g - k >= 15 && g >= 20)) add(band(g, 30, 40) || 1, `Gusts to ${kn(g)}kn can knock you off balance`);
    if (x != null) { const l = band(x, 0.8, 1.2); add(l, l ? `Waves up to ${metres(x)}: hard to stay on` : `Small waves, up to ${metres(x)}`); }
    if (S) { const l = band(sk, 1.5, 2.5); add(st.v < 0.15 ? l : inf(l), l ? `${S[0].toUpperCase() + S.slice(1)}: hard to paddle back against` : S[0].toUpperCase() + S.slice(1), true); }
  } else if (a === "kayak") {
    if (rel === "offshore") { const l = band(k, 15, 25); add(l, l ? `${W[0].toUpperCase() + W.slice(1)}: it blows you out to sea and gets stronger further out` : `Light offshore wind ${kn(k)}kn`); }
    else { const l = band(k, 20, 32); add(cross ? inf(l) : l, l ? `${W[0].toUpperCase() + W.slice(1)}: rough and tiring` : `Light ${W}`); }
    if (g >= 40) add(g >= 55 ? 2 : 1, `Gusts to ${kn(g)}kn`);
    if (x != null) { const l = band(x, 1.0, 1.8); add(l, l ? `Waves up to ${metres(x)}: a rough, tiring sea to paddle` : `Small waves, up to ${metres(x)}`); }
    if (S) { const l = band(sk, 2, 99); add(st.v < 0.15 ? l : inf(l), l ? `${S[0].toUpperCase() + S.slice(1)}: hard to paddle back against` : S[0].toUpperCase() + S.slice(1), true); }
  } else if (a === "surf") {
    // Bigger waves are the point here, so the rating is how demanding the surf is, not whether there is any.
    if (x != null) { const l = x < 1 ? 0 : x < 1.8 ? 1 : 2; add(l, x < 0.3 ? `Flat: little or no surf (up to ${metres(x)})` : x < 1 ? `Small waves, up to ${metres(x)}` : x < 1.8 ? `Waves up to ${metres(x)}: a solid size` : `Waves up to ${metres(x)}: big, heavy surf`); }
    if (hr.p != null) { const p = Math.round(hr.p); add(p >= 12 ? 1 : -1, p < 7 ? `${p}s period: short, weak wind swell` : p < 12 ? `${p}s period: medium swell` : `${p}s period: powerful groundswell, bigger sets`, p >= 12); }
    if (rel === "offshore") { const l = band(k, 20, 32); add(l, l ? `${W[0].toUpperCase() + W.slice(1)}: hard to paddle into waves, and it blows you out` : `Offshore wind ${kn(k)}kn: clean, smooth waves`); }
    else if (rel === "onshore") { const l = band(k, 12, 26); add(l, l ? `${W[0].toUpperCase() + W.slice(1)}: messy, choppy waves` : `Light ${W}`); }
    else { const l = band(k, 15, 28); add(inf(l), l ? `${W[0].toUpperCase() + W.slice(1)}: bumpy, uneven waves` : `Light ${W}`); }
    if (S && sk >= 2) add(1, `${S[0].toUpperCase() + S.slice(1)}: you'll drift along the beach`, true);
  } else if (a === "sail") {
    add(k < 6 ? -1 : k < 25 ? 0 : k < 37 ? 1 : 2, k < 6 ? `Very light wind, ${kn(k)}kn` : k < 25 ? `Good sailing breeze, ${kn(k)}kn` : k < 37 ? `Fresh to strong wind, ${kn(k)}kn: powerful and tiring` : `Strong wind, ${kn(k)}kn`);
    if (g >= 45) add(2, `Gusts to ${kn(g)}kn`); else if (g - k >= 15 && g >= 30) add(1, `Gusts to ${kn(g)}kn`);
    if (rel === "offshore" && k >= 12) add(1, `Offshore wind: shifty near the beach and stronger further out, and a capsized boat drifts out to sea`);
    // Swell and waves: out on the water, and at the shore when launching and landing (not with an offshore wind).
    if (x != null) { const p = hr.p != null ? Math.round(hr.p) : null, l = band(x, 1.0, 1.8);
      add(l, `Waves up to ${metres(x)}${p != null ? `, ${p}s period` : ""}: ${x < 1.0 ? "a small swell" : x < 1.8 ? "a lively sea, harder to keep the boat flat and to recover after a capsize" : "big waves, hard to sail through and to recover after a capsize"}${p != null && p < 6 && x >= 1.0 ? ", short and steep" : ""}`);
      if (st && st.v >= 0.4 && x >= 1.0 && ((hr.d != null && Math.cos((hr.d - ROT) * Math.PI / 180) > 0.25 && st.north) || (hr.d != null && Math.cos((hr.d - ROT) * Math.PI / 180) < -0.25 && !st.north)))   // d = where waves come from
        { if (!hits.some(h => h[0] === "swell" && h[1] === "stream")) add(1, `Waves running against the tidal stream: steeper, quicker-breaking waves`); } }
    if (S) add(sk >= 2 ? 1 : -1, S[0].toUpperCase() + S.slice(1), true);
  } else if (a === "boat") {
    // Boats at a tide race: the race sets the rating (likely calmest near slack, roughest with a hard stream against wind or swell).
    const rc = raceAt(T);
    if (rc) { const why = [rc.wind && "wind against the stream", rc.swell && "swell against the stream", rc.big && "a big sea"].filter(Boolean).join(", ");
      add(Math.min(2, rc.lv), rc.lv === 0 ? `${BEACH.race} likely calmest: near slack water` : `${BEACH.race} ${RACE_WORDS[rc.lv]}: stream ${sDir(rc.st.north)}, ${stageWord(rc.st, T)}${why ? ", " + why : ""}`); }
    add(k < 30 ? 0 : k < 45 ? 1 : 2, `${k < 30 ? "Wind" : "Strong wind"} ${kn(k)}${kn(g) > kn(k) ? "-" + kn(g) : ""}kn`);
    if (g >= 55) add(2, `Gusts to ${kn(g)}kn`);
    if (x != null) add(band(x, 1.5, 2.5), `Waves up to ${metres(x)}${hr.p != null ? `, ${Math.round(hr.p)}s period` : ""}`);
    add(-1, "Model stream speeds at the race are lower than pilots report; slack times shift with the weather");
  } else if (a === "dive") {
    if (x != null) { const l = band(x, 0.8, 1.2); add(l, l ? `Waves up to ${metres(x)}: surge underwater, and it stirs up the bottom` : `Small waves, up to ${metres(x)}`); }
    if (rel === "onshore") { const l = band(k, 20, 30); add(l, l ? `Choppy: ${W}` : `Light ${W}`); } else add(cross ? inf(k >= 35 ? 1 : 0) : k >= 35 ? 1 : 0, `${W[0].toUpperCase() + W.slice(1)}`);
    if (st) { const l = sk < 1 ? 0 : sk < 2 ? 1 : 2; add(l, l === 0 ? `Near slack water: the stream is at its weakest` : `${S[0].toUpperCase() + S.slice(1)}: ${l === 1 ? "you drift with it" : "strong for diving"}`, l === 1); }
    if (BEACH.race) add(-1, `Strong streams off the Bill: around slack water they ease for only a short time`);
    add(-1, "Underwater visibility isn't forecast");
  }
  if (a === "walk" || a === "fish") {
    // On the beach, rocks, pier or coast path, not in the water. Draft rules, rulebook "Walking" and "Fishing".
    const [g1, g2] = a === "walk" ? [50, 70] : [45, 65];
    add(g < g1 ? 0 : g < g2 ? 1 : 2, g < g1 ? `Wind ${kn(k)}${kn(g) > kn(k) ? "-" + kn(g) : ""}kn` : g < g2 ? `Blustery, gusts to ${kn(g)}kn: ${a === "walk" ? "hard going into the wind, and sand and spray blow about" : "hard to cast and to hold your footing"}` : `Gale-force gusts to ${kn(g)}kn can knock you off your feet`);
    // Fishing: waves at the shore (V3 shore impact), for anyone on the beach, rocks or a ledge by the water.
    if (a === "fish" && x != null) { const p = hr.p ?? 6, shore = BEACH.shoreK ?? 1, e = x * (p >= 10 ? 1.3 : p >= 8 ? 1.15 : 1) * shore, l = band(e, 1.2, 2.2);
      add(l, l === 0 ? `Small waves at the shore, up to ${metres(x)}` : `Waves up to ${metres(x)}${hr.p != null && p >= 8 ? ` with ${[8, 11, 18].includes(Math.round(p)) ? "an" : "a"} ${Math.round(p)}s period` : ""} ${shore > 1.2 ? "washing over low rocks and ledges" : "surging up the beach"}`); }
    // T4 rising-tide notice: big-tide beaches only.
    const td = tideAt(T), lvNow = levelAt(T), dh = td && lvNow != null && td.next.h != null ? Math.abs(td.next.h - lvNow) : null;
    if (BEACH.bigTide && td) { if (td.rising) add(dh != null && dh >= 1 ? 1 : -1, `Tide rising: high at ${clock(td.next.t)}${dh != null ? `, the sea will rise another ${dh.toFixed(1)}m` : ""}. ${a === "fish" ? "Rocks, sandbars and" : "Bays and"} paths under cliffs can be cut off well before high water`);
      else add(0, `Tide falling: low at ${clock(td.next.t)}`); }
    // V5 sneaker waves: long-period swell sends the odd wave much further up the beach.
    if (x != null && hr.p != null && hr.p >= 12 && x >= 1.2) add(x >= 2 ? 2 : 1, `Sneaker waves: ${Math.round(hr.p)}s swell up to ${metres(x)} can send the odd wave much further up the ${a === "fish" ? "beach or rocks" : "beach"} than the rest, without warning`);
    // E6 heat, E7 UV, E8 thunderstorms.
    if (hr.c != null && hr.c >= 28) add(hr.c >= 32 ? 2 : 1, `${hr.c >= 32 ? "Very hot" : "Hot"}, ${Math.round(hr.c)}°C: little shade on a beach`);
    if (hr.uv != null && hr.uv >= 6) add(1, `UV ${Math.round(hr.uv)} (${hr.uv >= 11 ? "extreme" : hr.uv >= 8 ? "very high" : "high"}): skin burns quickly`);
    if (hr.code != null && hr.code >= 95) add(2, a === "fish" ? "Thunderstorms: a long rod on an open beach or rocks attracts lightning" : "Thunderstorms: lightning on an open beach or headland");
    if (a === "fish" && S && sk >= 2) add(-1, `${S[0].toUpperCase() + S.slice(1)}: strong enough to drag light tackle along the shore`);
  }
  if (!BEACH.streams && (a === "swim" || a === "dive")) add(-1, "Almost no tidal stream here, but strong wind can set up a current");
  for (const h of hits) add(2, h[2]);
  if (wvt && a !== "boat" && a !== "walk" && a !== "fish" && !hits.some(h => h[0] === "wind" && h[1] === "stream")) add(1, `Wind over tide: wind against the stream makes a short, steep, choppy sea`);
  if (hr.vis != null) { const km = hr.vis / 1000; if (km < 2) add(km < 1 ? 2 : 1, km < 1 ? "Fog: you can't see or be seen" : `Poor visibility, ${km.toFixed(1)}km`); }
  { const rr = ripRisk(hr); if (rr && a !== "sail" && a !== "boat" && a !== "walk" && a !== "fish") add(rr === "likely" && a === "swim" ? 2 : 1, `Rip currents ${rr} with this swell`); }
  if (hr.day === 0) add(a === "swim" || a === "boat" || a === "walk" || a === "fish" ? 1 : 2, "It's dark");
  // Cold water (21 Dec 2026): a warning below 10°C; 10-15°C is an i line (true all winter, so not counted as a warning). Was a warning below 15°C.
  // William (23 Dec): for diving, going in is the point, so say what divers usually wear at that temperature instead (a fact, not advice).
  const DIVE_WEAR = c => c < 10 ? "divers usually wear a drysuit with hood and gloves" : c < 15 ? "divers usually wear a drysuit, or a 7mm semi-dry with hood, gloves and boots"
    : c < 20 ? "divers usually wear a 5 to 7mm wetsuit with a hood" : c < 25 ? "divers usually wear a 3 to 5mm wetsuit" : "divers usually wear a 3mm wetsuit or a shorty";
  // William (23 Dec): for swimming too, going in is the point: say how cold water affects an unprotected swimmer over time
  // (the RNLI / RYA 1-10-1 guidance: cold water shock in the first minute, arms and legs can weaken within about 10 minutes, hypothermia from about an hour).
  const SWIM_COLD = () => "without a wetsuit, cold water shock hits in the first minute, and arms and legs can weaken within 10 minutes (depending on the individual)";
  if (PA_WARN && hr.sea != null && hr.sea < 15 && a !== "walk") add(1, `Cold water, ${Math.round(hr.sea)}°C: ${a === "dive" ? DIVE_WEAR(hr.sea) : a === "swim" ? SWIM_COLD(hr.sea) : "cold water shock if you go in"}`, hr.sea >= 10);
  else if (a === "dive" && hr.sea != null) add(-1, `Water ${Math.round(hr.sea)}°C: ${DIVE_WEAR(hr.sea)}`);
  else if (hr.sea != null && hr.sea < 12 && a !== "dive" && a !== "sail" && a !== "boat" && a !== "walk" && a !== "fish") add(-1, `Water ${Math.round(hr.sea)}°C: cold water shock if you go in`);
  const lv = Math.max(0, ...P.map(p => p[0]));
  return { lv, P, score: lv * 100 + P.reduce((n, p) => n + Math.max(0, p[0]), 0) };
}
// The best stretch of daylight on the day shown: the hours with the best rating, the longest run first.
function bestTime(a, T) {
  const now = Date.now(), hs = (D?.hours ?? []).filter(h => dayKey(h.t) === dayKey(T) && h.day === 1 && h.t >= now - HOUR);
  let best = null, run = null;
  for (const h of hs) { const r = planAt(a, h.t); if (!r) { run = null; continue; }
    if (run && r.score === run.score && h.t - run.end <= HOUR) run.end = h.t; else run = { score: r.score, lv: r.lv, start: h.t, end: h.t };
    if (!best || run.score < best.score || (run.score === best.score && run.end - run.start > best.end - best.start)) best = { ...run }; }
  return best;
}
// Reason flags, LIVE for all since v=143 (tester's idea via William, 21 Dec): red, amber and green flags (William, 21 Dec: red = serious dangers at the top, amber = potential hazards in the middle, green = gentle conditions; rulebook "Planning Assistant flags"), reasons sorted red first; ?icons=tri previews triangles, ?icons=off the old plain marks (remembered per phone), ?icons=flag returns.
const ICONS = (() => { const q = new URLSearchParams(location.search).get("icons"); try { if (q === "flag" || q === "tri" || q === "off") localStorage.setItem("tc-icons", q); const v = localStorage.getItem("tc-icons") || "flag"; return v === "off" ? null : v; } catch { return q === "off" ? null : q === "tri" ? "tri" : "flag"; } })();
const SV = b => `<svg viewBox="0 0 20 20" width="20" height="20" aria-hidden="true">${b}</svg>`,
  I_TICK = SV('<circle cx="10" cy="10" r="9" fill="#2E8B57"/><path d="M5.6 10.3l3 3 5.8-6.4" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'),
  I_INFO = SV('<circle cx="10" cy="10" r="9" fill="#3F7FBF"/><circle cx="10" cy="6" r="1.4" fill="#fff"/><path d="M10 9v6" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/>'),
  flag = c => SV(`<path d="M5 2.5v16" stroke="#20243F" stroke-width="2" stroke-linecap="round"/><path d="M6 3h10.5l-2.6 3.8 2.6 3.8H6z" fill="${c}"/>`),
  tri = c => SV(`<path d="M10 2L18.6 17.5H1.4z" fill="${c}" stroke="${c}" stroke-width="1.6" stroke-linejoin="round"/><path d="M10 7.4v5" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><circle cx="10" cy="14.8" r="1.25" fill="#fff"/>`);
const ICON_SVG = { flag: [flag("#2E8B57"), flag("#E07B00"), flag("#C0392B"), I_INFO], tri: [I_TICK, tri("#E07B00"), tri("#C0392B"), I_INFO] };
const I_WARN = SV('<path d="M10 1.8L19 17.6H1z" fill="#E8B10C" stroke="#E8B10C" stroke-width="1.8" stroke-linejoin="round"/><path d="M10 6.9v5.4" stroke="#20243F" stroke-width="2.3" stroke-linecap="round"/><circle cx="10" cy="14.9" r="1.3" fill="#20243F"/>');
// Warnings at an hour: every reason rated moderate or challenging, the most serious first (collisions are among them).
// One warning per element (William, 21 Dec: "never have more than one warning per element"; rulebook "Risk Awareness").
// Each reason belongs to one element, or to two when they collide (wind against tide, swell against tide, wind against swell).
// Elements linked by a collision share one line, led by the collision; otherwise one line per element, led by its main fact,
// with the other reasons' details joined on. Strong-but-not-dangerous lines (i) only show for elements with no warning.
const elOf = t => /^(Wind against tide|Wind over tide)/.test(t) ? ["wind", "stream"] : /^(Swell against tide|Waves running against)/.test(t) ? ["waves", "stream"]
  : /^Wind against swell/.test(t) ? ["wind", "waves"] : / Race /.test(t) ? ["stream"] : /^(Waves|Small waves|Big waves|Flat|Entry and exit|Sneaker|\d+s period)/.test(t) ? ["waves"]
  : /^(Stream|Slack|Near slack)/.test(t) ? ["stream"] : /^(Fog|Poor visibility)/.test(t) ? ["vis"] : /^It's dark/.test(t) ? ["dark"] : /^(Cold water|Water )/.test(t) ? ["water"]
  : /^Rip/.test(t) ? ["rip"] : /^Tide /.test(t) ? ["tide"] : /^(Hot|Very hot)/.test(t) ? ["heat"] : /^UV/.test(t) ? ["uv"] : /^Thunder/.test(t) ? ["thunder"] : ["wind"];
const lc = t => t[0].toLowerCase() + t.slice(1), headOf = t => { const i = t.indexOf(": "); return i < 0 ? [t, null] : [t.slice(0, i), t.slice(i + 2)]; };
const joinAnd = a => a.join("; ");   // details often hold commas, so a semicolon keeps them apart
function mergeWarn(P) {
  const W = P.map((p, i) => ({ lv: p[0], t: p[1], pw: !!p[2], i, el: elOf(p[1]) })), ws = W.filter(w => w.lv >= 1 && !w.pw), up = {};
  const find = e => (up[e] ??= e) === e ? e : (up[e] = find(up[e]));
  for (const w of ws) for (const e of w.el.slice(1)) up[find(e)] = find(w.el[0]);
  const groups = new Map();
  for (const w of ws) { const g = find(w.el[0]); if (!groups.has(g)) groups.set(g, []); groups.get(g).push(w); }
  const out = [...groups.values()].map(g => {
    const lead = g.filter(w => w.el.length > 1).sort((a, b) => b.lv - a.lv)[0]
      ?? g.filter(w => /^Waves up to/.test(w.t)).sort((a, b) => headOf(b.t)[0].length - headOf(a.t)[0].length || b.lv - a.lv)[0]
      ?? g.find(w => /wind,? \d/i.test(headOf(w.t)[0]))   // the main wind line leads its group (gusts join it)
      ?? [...g].sort((a, b) => b.lv - a.lv || a.i - b.i)[0];
    const [head, d0] = headOf(lead.t), wave = /^Waves up to/.test(head), ds = d0 ? [d0] : [];
    // Other reasons add their details (a collision already names the elements, so only details there).
    for (const w of g) { if (w === lead) continue; const [h, d] = headOf(w.t); const x = d && (h === head || lead.el.length > 1 || (wave && /^Waves up to/.test(h))) ? d : lc(w.t); if (!ds.includes(x)) ds.push(x); }
    return [Math.max(...g.map(w => w.lv)), ds.length ? `${head}: ${joinAnd(ds)}` : head, Math.min(...g.map(w => w.i)), new Set(g.flatMap(w => w.el))];
  }).sort((a, b) => b[0] - a[0] || a[2] - b[2]);
  const used = new Set(out.flatMap(o => [...o[3]]));
  return { warn: out.map(o => [o[0], o[1]]), info: W.filter(w => w.lv >= 1 && w.pw && !w.el.some(e => used.has(e))).map(w => [w.lv, w.t, 1]) };
}
const warnsAt = (a, T) => { const r = planAt(a, T); return r ? mergeWarn(r.P).warn : null; };
// Strong or powerful, not dangerous in itself: shown with an i under the warnings, never counted as a warning.
const powerAt = (a, T) => { const r = planAt(a, T); return r ? mergeWarn(r.P).info : []; };
// Green ticks (William, 21 Dec 2026; PREVIEW behind ?ticks=1 until he approves): one line each, under the warnings and i lines,
// for elements that are gentle at this hour. An element is a warning, an i or a tick, never two. Ticks describe conditions and
// never say "safe". Moonlight is the exception to one-per-element: "It's dark" stays a warning beside it. Rulebook "Ticks" (G1-G5).
const TICKS = (() => { const q = new URLSearchParams(location.search).get("ticks"); try { if (q === "1") localStorage.setItem("tc-ticks", "1"); if (q === "0") localStorage.removeItem("tc-ticks"); return localStorage.getItem("tc-ticks") === "1"; } catch { return q === "1"; } })();
function ticksAt(a, T) {
  const r = planAt(a, T); if (!r) return [];
  const m = mergeWarn(r.P), used = new Set([...m.warn, ...m.info].flatMap(p => elOf(p[1]))), hr = hourAt(T), st = streamAt(T), out = [];
  const k = kmh(hr.k), g = hr.g != null ? kmh(hr.g) : k, x = hr.x;
  if (!used.has("wind") && k < 15 && g < 25) out.push(k < 5 ? "Calm" : "Light wind");                       // G1
  if (!used.has("waves") && a !== "surf" && x != null && x < 0.5) out.push(x < 0.2 ? "Flat sea" : "Small swell");   // G2
  if (!used.has("stream") && st && BEACH.streams) { const sk = sKmh(st); if (st.v < 0.15) out.push("Slack water"); else if (sk < 1) out.push("Weak tidal stream"); }   // G3
  const clear = hr.code != null && hr.code <= 1;
  if (clear && hr.day === 1 && !used.has("vis")) out.push("Clear skies");                                     // G4
  // G5 moonlight: night, the moon at least 5° up, at least 40% lit, and a clear or mainly clear sky.
  if (clear && hr.day === 0) { const lit = (1 - Math.cos(2 * Math.PI * moonAge(T) / SYN)) / 2;
    if (lit >= 0.4 && SC.moonAlt(T, SPOT.lat, SPOT.lon) >= 5 * Math.PI / 180) out.push(lit >= 0.9 ? "Bright moonlight" : "Moonlight"); }
  return out;
}
// The daylight stretch with the fewest warnings, the longest run first.
function fewestWarn(a, T) { const now = Date.now(), hs = (D?.hours ?? []).filter(h => dayKey(h.t) === dayKey(T) && h.day === 1 && h.t >= now - HOUR);
  let best = null, run = null;
  for (const h of hs) { const w = warnsAt(a, h.t); if (!w) { run = null; continue; } const n = w.length;
    if (run && n === run.n && h.t - run.end <= HOUR) run.end = h.t; else run = { n, start: h.t, end: h.t };
    if (!best || run.n < best.n || (run.n === best.n && run.end - run.start > best.end - best.start)) best = { ...run }; }
  return best; }
function renderWarn(T, card) {
  $("planTitle").textContent = "Risk Awareness";
  const w = warnsAt(act, T), pw = powerAt(act, T), name = ACTS[act].toLowerCase();
  if (!w) { card.innerHTML = `<p>No forecast for this time yet.</p>`; return; }
  const b = fewestWarn(act, T), d0 = dayWord(T).replace(/'s$/, ""), dw = /^(Today|Tomorrow)$/.test(d0) ? d0.toLowerCase() : d0, n = w.length;
  const tk = TICKS ? ticksAt(act, T).map(t => `<li class="tk"><span>${I_TICK}</span>${esc(t)}</li>`).join("") : "";
  card.classList.add("icons", "warn-mode");
  card.innerHTML = (n
    ? `<p class="verdict wv"><b>${n} warning${n > 1 ? "s" : ""}</b>&nbsp;for ${name} at ${clock(T)}</p><ul class="why">${w.map(p => `<li><span>${I_WARN}</span>${esc(p[1])}</li>`).join("")}${pw.map(p => `<li class="pw"><span>${I_INFO}</span>${esc(p[1])}</li>`).join("")}${tk}</ul>`
    // Nothing flagged must never read as "safe" (William's rule: describe, never recommend).
    : `<p class="verdict wv"><b>No warnings</b>&nbsp;for ${name} at ${clock(T)}</p>${pw.length || tk ? `<ul class="why">${pw.map(p => `<li class="pw"><span>${I_INFO}</span>${esc(p[1])}</li>`).join("")}${tk}</ul>` : ""}`)
    // Optimum window (William, 21 Dec: "the lowest risk is ..:.."): worked out from these same warnings, and only ever the lowest
    // compared with the rest of that day's daylight, so on a rough day it can still carry warnings.
    + `<p class="best"><b>Optimum window ${dw === "today" || dw === "tomorrow" ? dw : "on " + dw}:</b> ${b ? `the lowest risk ${dw === "today" ? "of the day" : "that day"} is <b>${clock(b.start)}${b.end > b.start ? " to " + clock(b.end + HOUR) : ""}</b>, with ${b.n ? `${b.n} warning${b.n > 1 ? "s" : ""}` : "no warnings"}` : "no daylight hours left"}</p>`
    + (BEACH.actsNote ? `<p class="disc">${esc(BEACH.actsNote)}</p>` : "")
    + `<p class="disc">We never recommend doing something or not doing it. Conditions that are easy for one person can be challenging for someone else, depending on your <b>experience and skill</b>, <b>risk tolerance</b>, <b>fitness</b> and the <b>quality of your equipment</b>. Always look at the sea yourself.</p><p class="draft">Draft warnings for the beta.</p>`;
}
function renderPlan(T) {
  $("actChips").innerHTML = Object.entries(ACTS).map(([k, n]) => `<button type="button" class="chip${k === act ? " on" : ""}" data-act="${k}" aria-pressed="${k === act}">${n}</button>`).join("");
  const card = $("planCard");
  if (act === "surf" && !SURF_BEACH) { card.innerHTML = `<p class="nosurf">${NOT_SURF}</p>`; return; }
  if (PA_WARN) return renderWarn(T, card);
  $("planTitle").textContent = "Planning Assistant";
  const r = planAt(act, T);
  if (!r) { card.innerHTML = `<p>No forecast for this time yet.</p>`; return; }
  const b = bestTime(act, T), dw = dayWord(T).replace(/'s$/, "").toLowerCase();
  const icon = l => ICONS ? ICON_SVG[ICONS][l < 0 ? 3 : l] : l < 0 ? "i" : ["✓", "!", "✕"][l];
  card.classList.toggle("icons", !!ICONS);
  card.innerHTML = `<p class="verdict v${r.lv}"><span class="dot"></span><span><b>${VERDICT[r.lv]}</b> conditions for ${ACTS[act].toLowerCase()} at ${clock(T)}</span></p>`
    + `<ul class="why">${(ICONS === "flag" ? [...r.P].sort((x, y) => (y[0] < 0 ? -0.5 : y[0]) - (x[0] < 0 ? -0.5 : x[0])) : r.P).map(p => `<li class="l${p[0]}"><span>${icon(p[0])}</span>${esc(p[1])}</li>`).join("")}</ul>`
    // The day's best stretch, with its rating first, so a challenging day never reads as a go-ahead.
    + `<p class="best"><b>Optimum window ${dw === "today" ? "today" : "on " + dw}:</b> ${b ? (b.lv === 2 ? "none: <b>challenging</b> all day in daylight" : `${clock(b.start)}${b.end > b.start ? " to " + clock(b.end + HOUR) : ""}, <b>${VERDICT[b.lv].toLowerCase()}</b> conditions`) : "no daylight hours left"}</p>`
    + (ICONS === "flag" ? `<p class="key">${[[2, "serious dangers"], [1, "potential hazards"], [0, "gentle conditions"]].map(([l, t]) => `<span>${ICON_SVG.flag[l]}${t}</span>`).join("")}</p>` : "")
    + (BEACH.actsNote ? `<p class="disc">${esc(BEACH.actsNote)}</p>` : "")
    + `<p class="disc">We never recommend doing something or not doing it. Conditions that are easy for one person can be challenging for someone else, depending on your <b>experience and skill</b>, <b>risk tolerance</b>, <b>fitness</b> and the <b>quality of your equipment</b>. Always look at the sea yourself.</p><p class="draft">Draft ratings for the beta.</p>`;
}
$("actChips").addEventListener("click", e => { const b = e.target.closest("[data-act]"); if (!b) return; act = b.dataset.act; localStorage.setItem("tc-act", act); renderPlan(viewAt()); });

// Today's Tidal Intensity: how the moon makes strong springs and weak neaps, for the day being shown (drafts for William).
const F_DATE = fmt({ weekday: "long", day: "numeric", month: "long" });
function intensityRead(T) {
  const a = moonAge(T), half = SYN / 2, d = a % half, cf = coefOf(T), dw = dayWord(T);
  const syz = T + (half - d) * DAY, quart = T + ((d < half / 2 ? half / 2 : 1.5 * half) - d) * DAY;   // next new/full moon, next half moon
  const nextBig = a < half ? "full moon" : "new moon", nextHalf = a < half ? (d < half / 2 ? "first quarter" : "last quarter") : (d < half / 2 ? "last quarter" : "first quarter");
  const ps = tidesOf(), pairs = ps.slice(1).map((p, i) => [p, ps[i]]).filter(([p, q]) => dayKey(p.t) === dayKey(T) || dayKey(q.t) === dayKey(T)),
    rng = pairs.length ? Math.max(...pairs.map(([p, q]) => Math.abs(p.h - q.h))) : null;   // the day's biggest rise or fall
  const word = cf == null ? null : cf < 45 ? "<b>weak neaps</b>" : cf > 85 ? "<b>strong springs</b>" : d < half / 2 ? "<b>easing</b> from strong springs towards weak neaps" : "<b>building</b> from weak neaps towards strong springs";
  const nm = moonName(a).toLowerCase().replace(/ moon$/, ""), m = /quarter/.test(nm) ? "at its " + nm : nm;
  const out = [`<p>${dw} moon is <b>${m}</b>, ${Math.round(a)} days after the last new moon.${word ? ` The tides are ${word}` : ""}${rng != null && isFinite(rng) ? `, with the sea rising and falling up to <b>${rng.toFixed(1)}m</b> between high and low water` : ""}${word ? "." : ""}</p>`,
    `<p>The bar fills from weak neaps on the left to strong springs on the right. It compares this day's tidal range with the last two weeks and the next few days.</p>`,
    `<h3>Strong springs</h3><p>At <b>new moon</b> and <b>full moon</b>, the sun and the moon are in a line. The sun's pull adds to the moon's, so the tide waves that travel along our coasts are bigger: higher highs, lower lows, and the fastest tidal streams. The name has nothing to do with the season: the tide "springs up".</p>`,
    `<h3>Weak neaps</h3><p>At the <b>first quarter</b> and <b>last quarter</b> (the half moons), the sun pulls at right angles to the moon and partly cancels it out. The tide waves are smaller: lower highs, higher lows, and gentler streams.</p>`,
    `<h3>The fortnightly rhythm</h3><p>So the tides swing from strong springs to weak neaps and back about every two weeks, taking about a week each way. Around the UK the biggest tides come a day or two after the new or full moon, because the sea takes time to respond. The very biggest strong springs of the year come around the equinoxes in March and September.</p>`,
    `<h3>What's coming</h3><p>${[[quart, `The next ${nextHalf} is around <b>${F_DATE.format(new Date(quart))}</b>, so expect weak neaps a day or two after.`], [syz, `The next ${nextBig} is around <b>${F_DATE.format(new Date(syz))}</b>, so expect strong springs a day or two after.`]].sort((x, y) => x[0] - y[0]).map(x => x[1]).join(" ")}</p>`,
    `<h3>What it means for you</h3><p>On strong springs ${!BEACH.streams ? "" : `the streams ${BEACH.key === "deal" ? "at Deal run hardest, especially going north" : `at ${BEACH.name} run hardest`}, `}the sea comes further up the beach at high water and goes further out at low water, so the beach changes fast in the middle of the tide. On weak neaps ${BEACH.streams ? "the streams are gentler and " : ""}the sea moves less, which makes them a better time for beginners, families and longer trips.</p>`];
  return out;
}
function openIntensity() {
  const T = viewAt();
  $("sheetTitle").textContent = dayWord(T) + " Tidal Intensity";
  $("sheetBody").innerHTML = `<p class="when">${F_DAY.format(new Date(T))} at ${BEACH.place}</p>` + intensityRead(T).join("");
  $("sheet").hidden = false; $("sheetClose").focus();
}
$("gaugeBtn").addEventListener("click", openIntensity);
$("gaugeTrack").addEventListener("click", openIntensity);
function openFact(key) {
  const now = Date.now();
  $("sheetTitle").textContent = FACT_NAMES[key];
  $("sheetBody").innerHTML = `<p class="when">${key === "water" || key === "uv" ? "Today, " + F_DAY.format(new Date(now)) : F_DAY.format(new Date(now)) + ", " + clock(now)} at ${BEACH.place}</p>` + FACT_READ[key]().join("");
  $("sheet").hidden = false; $("sheetClose").focus();
}
$("facts").addEventListener("click", e => { const b = e.target.closest("[data-fact]"); if (b) openFact(b.dataset.fact); });
// Why the sea may not match the forecast: one short note at the bottom of each element's pop-up (William, 23 Dec; rulebook P14).
const DISC = { streams: T => { const st = streamAt(T), b = streamAt(T - HOUR); return (st && (st.turn - T < 1.5 * HOUR || !b || b.north !== st.north) ? `<b>${SLACK_DISC}</b> ` : "") + STREAM_DISC; },
  wind: () => WIND_DISC, swell: () => SWELL_DISC, tide: () => BEACH.bigTide ? TIDE_DISC : "" };
function openReading(key) {
  const T = viewAt();
  $("sheetTitle").textContent = NAMES[key];
  $("sheetBody").innerHTML = `<p class="when">${F_DAY.format(new Date(T))}, ${clock(T)} at ${BEACH.place}</p>` + READ[key](T).join("") +
    (DISC[key]?.(T) ? `<p class="when disc-note">${DISC[key](T)}</p>` : "") +
    (LESSONS[key] ? `<button type="button" class="learn-more" id="learnMore">Learn more about ${NAMES[key].toLowerCase()}</button>` : "");
  $("learnMore")?.addEventListener("click", () => openLesson(key));
  $("sheet").hidden = false; $("sheetClose").focus();
}
// The stretches pop-up (wording approved by William, 20 Dec). Each stretch is drawn with the same figure as the scene, at one moment of its loop.
const STRETCHES = [
  ["Reach and side bend", "Shoulders, sides and back", 9.2, "Reach both arms up tall. Take one arm over your head and lean slowly the other way, letting your other hand slide down your leg. Hold for about 15 seconds, then swap sides."],
  ["Elbow behind the head", "Shoulders and the backs of the arms", 24, "Lift one arm, bend the elbow and let your hand drop behind your head. Use your other hand to ease the elbow back gently. Hold for about 15 seconds, then swap arms."],
  ["Hands behind the back", "Chest and the fronts of the shoulders", 18.6, "Link your hands behind your back, draw your shoulders back and down, and lift your hands a little away from you. Hold for about 15 seconds."]];
function openStretch() {
  const keep = { ...Y }; Object.assign(Y, { ox: -55, ph: 240, sc: 1, sx: 1.1 });
  const fig = t => `<svg viewBox="-62 -12 124 272" width="62" height="136" aria-hidden="true" style="flex:none"><g fill="${C.ink}" transform="translate(0 250)">${youFig3(t)}</g></svg>`;
  const figs = STRETCHES.map(([, , t]) => BEACH.pose === "watch" ? "" : fig(t)); Object.assign(Y, keep);
  $("sheetTitle").textContent = "Don't forget to stretch!";
  $("sheetBody").innerHTML = `<p>The sea is colder than your body, and cold muscles are stiff. A minute or two of gentle stretching on the beach warms up your shoulders, back and arms, loosens the joints and gives your breathing a chance to settle before the cold water hits. Whether you swim, paddle, sail or dive, these are the muscles that do the work in the first few minutes.</p>
<p>Three quick stretches, about 15 seconds each. Move slowly, don't bounce, and ease off if anything hurts.</p>` +
    STRETCHES.map(([h, what, , how], i) => `<div style="display:flex;gap:12px;align-items:center;margin:10px 0">${figs[i]}<div><h3 style="margin:0 0 2px">${i + 1}. ${h}</h3><p style="margin:0 0 4px;font-size:14px"><b>${what}</b></p><p style="margin:0">${how}</p></div></div>`).join("");
  $("sheet").hidden = false; $("sheetClose").focus();
}
document.addEventListener("click", e => { if (e.target.closest?.("#stretchTip")) openStretch(); });
function openLesson(key) {
  const [title, parts] = LESSONS[key];
  $("sheetTitle").textContent = title;
  $("sheetBody").innerHTML = parts.map(([h, p]) => `<h3>${h}</h3><p>${p}</p>`).join("") + '<p class="draft">Draft lesson for the beta. Full animated lessons are coming.</p>';
  $("sheet").hidden = false; $("sheetClose").focus();
}



// ---------- Sun and moon rise and set (worked out on the phone) ----------
// Formulas after SunCalc by Vladimir Agafonkin (BSD-2-Clause), https://github.com/mourner/suncalc
const SC = (() => { const PI = Math.PI, sin = Math.sin, cos = Math.cos, tan = Math.tan, asin = Math.asin, atan = Math.atan2, acos = Math.acos, rad = PI / 180, J1970 = 2440588, J2000 = 2451545, e = rad * 23.4397;
  const toDays = t => t / DAY - 0.5 + J1970 - J2000, fromJ = j => (j + 0.5 - J1970) * DAY;
  const ra = (l, b) => atan(sin(l) * cos(e) - tan(b) * sin(e), cos(l)), dec = (l, b) => asin(sin(b) * cos(e) + cos(b) * sin(e) * sin(l));
  const alt = (H, phi, d) => asin(sin(phi) * sin(d) + cos(phi) * cos(d) * cos(H)), sid = (d, lw) => rad * (280.16 + 360.9856235 * d) - lw;
  const refr = h => 0.0002967 / tan(Math.max(h, 0) + 0.00312536 / (Math.max(h, 0) + 0.08901179));
  const sunTimes = (t, lat, lng) => { const lw = rad * -lng, phi = rad * lat, d = toDays(t), J0 = 0.0009, n = Math.round(d - J0 - lw / (2 * PI)), ds = J0 + lw / (2 * PI) + n;
    const M = rad * (357.5291 + 0.98560028 * ds), L = M + rad * (1.9148 * sin(M) + 0.02 * sin(2 * M) + 0.0003 * sin(3 * M)) + rad * 102.9372 + PI, de = dec(L, 0);
    const noon = J2000 + ds + 0.0053 * sin(M) - 0.0069 * sin(2 * L), w = acos((sin(-0.833 * rad) - sin(phi) * sin(de)) / (cos(phi) * cos(de)));
    const set = J2000 + J0 + (w + lw) / (2 * PI) + n + 0.0053 * sin(M) - 0.0069 * sin(2 * L);
    return { rise: fromJ(noon - (set - noon)), set: fromJ(set) }; };
  const moonAlt = (t, lat, lng) => { const lw = rad * -lng, phi = rad * lat, d = toDays(t), L = rad * (218.316 + 13.176396 * d), M = rad * (134.963 + 13.064993 * d), F = rad * (93.272 + 13.22935 * d);
    const l = L + rad * 6.289 * sin(M), b = rad * 5.128 * sin(F), h = alt(sid(d, lw) - ra(l, b), phi, dec(l, b)); return h + refr(h); };
  // Moonrise and moonset within the day starting at t0 (midnight); either can be missing on some days.
  const moonTimes = (t0, lat, lng) => { const hc = 0.133 * rad, at = hr => moonAlt(t0 + hr * HOUR, lat, lng) - hc; let h0 = at(0), rise = null, set = null;
    for (let i = 1; i <= 24; i += 2) { const h1 = at(i), h2 = at(i + 1), a = (h0 + h2) / 2 - h1, b = (h2 - h0) / 2, xe = -b / (2 * a), ye = (a * xe + b) * xe + h1, D = b * b - 4 * a * h1;
      let roots = 0, x1 = 0, x2 = 0;
      if (D >= 0) { const dx = Math.sqrt(D) / (Math.abs(a) * 2); x1 = xe - dx; x2 = xe + dx; if (Math.abs(x1) <= 1) roots++; if (Math.abs(x2) <= 1) roots++; if (x1 < -1) x1 = x2; }
      if (roots === 1) { if (h0 < 0) rise = i + x1; else set = i + x1; } else if (roots === 2) { rise = i + (ye < 0 ? x2 : x1); set = i + (ye < 0 ? x1 : x2); }
      if (rise != null && set != null) break; h0 = h2; }
    return { rise: rise != null ? t0 + rise * HOUR : null, set: set != null ? t0 + set * HOUR : null }; };
  return { sunTimes, moonTimes, moonAlt }; })();
const ldnMidnight = T => { const [h, m] = F_CLOCK.format(new Date(T)).split(":").map(Number); return Math.floor(T / 60000) * 60000 - (h * 60 + m) * 60000; };
const SKY_ICON = {
  sunrise: '<path d="M3 18h18M6.5 18a5.5 5.5 0 0 1 11 0M12 3v6M9.5 5.5L12 3l2.5 2.5"/>',
  sunset: '<path d="M3 18h18M6.5 18a5.5 5.5 0 0 1 11 0M12 3v6M9.5 6.5L12 9l2.5-2.5"/>',
  moonrise: '<path d="M3 20h18M15 17a5 5 0 1 1-5.5-6.5 4 4 0 0 0 5.5 6.5zM18 4v6M15.5 6.5L18 4l2.5 2.5"/>',
  moonset: '<path d="M3 20h18M15 17a5 5 0 1 1-5.5-6.5 4 4 0 0 0 5.5 6.5zM18 4v6M15.5 7.5L18 10l2.5-2.5"/>' };
function renderSky(T) {
  const t0 = ldnMidnight(T), s = SC.sunTimes(t0 + 12 * HOUR, SPOT.lat, SPOT.lon), m = SC.moonTimes(t0, SPOT.lat, SPOT.lon);
  const item = (k, t, label) => `<span class="sky-i" title="${label}"><svg viewBox="0 0 24 24" aria-hidden="true">${SKY_ICON[k]}</svg><span class="sr">${label} </span>${t != null && isFinite(t) ? clock(t) : "–"}</span>`;
  $("skySun").innerHTML = item("sunrise", s.rise, "Sunrise") + item("sunset", s.set, "Sunset");
  $("skyMoon").innerHTML = [["moonrise", m.rise, "Moonrise"], ["moonset", m.set, "Moonset"]].sort((a, b) => (a[1] ?? 9e15) - (b[1] ?? 9e15)).map(x => item(...x)).join("");
}
// ---------- Share card: an image of the scene for the time shown, to send to friends (e.g. on WhatsApp) ----------
const APP_URL = "https://tidalcompass.github.io/tidal-compass-deal/";
const loadImg = src => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = no; i.src = src; });
const rrect = (g, x, y, w, h, r) => { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); };
const FONT = '-apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", Arial, sans-serif';
async function shareCard() {
  const T = viewAt(), scene = $("scene"), sw = scene.clientWidth, sh = scene.clientHeight, P = 16, k = 1080 / (sw + 2 * P);
  const headH = 92, footH = 96, W = sw + 2 * P, H = headH + sh + footH;
  const cv = document.createElement("canvas"); cv.width = Math.round(W * k); cv.height = Math.round(H * k);
  const g = cv.getContext("2d"); g.scale(k, k);
  g.fillStyle = "#FFD700"; g.fillRect(0, 0, W, H);
  const txt = (t, x, y, size, weight = 400, col = C.ink, align = "left") => { g.font = `${weight} ${size}px ${FONT}`; g.fillStyle = col; g.textAlign = align; g.fillText(t, x, y); return g.measureText(t).width; };
  // Header: name, place and time, today's tides and water.
  try { const logo = await loadImg("logo-132.png"); g.drawImage(logo, W - P - 48, 14, 48, 48); } catch {}
  txt("Tidal Compass", P, 36, 24, 700);
  txt(`${BEACH.place} · ${F_DAY.format(new Date(T))}, ${clock(T)}`, P, 60, 16, 500);
  const day = tidesOf().filter(p => dayKey(p.t) === dayKey(T)), tl = kk => day.filter(p => p.k === kk).map(p => clock(p.t)).join(" · ") || "–";
  let x = P; x += txt("High ", x, 84, 15, 700); x += txt(tl(1) + "    ", x, 84, 15); x += txt("Low ", x, 84, 15, 700); txt(tl(-1), x, 84, 15);
  // The scene: the drawing, then the strips on top, as on screen.
  const svg = $("sceneSvg").cloneNode(true); svg.setAttribute("xmlns", "http://www.w3.org/2000/svg"); svg.setAttribute("width", sw); svg.setAttribute("height", sh); svg.setAttribute("font-family", FONT);
  svg.querySelectorAll('line[stroke-dasharray="1.5 2.5"]').forEach(l => l.remove());   // no "tap me" dots on a picture
  const img = await loadImg("data:image/svg+xml;charset=utf-8," + encodeURIComponent(new XMLSerializer().serializeToString(svg)));
  g.save(); rrect(g, P, headH, sw, sh, 16); g.clip(); g.fillStyle = C.sand; g.fillRect(P, headH, sw, sh); g.drawImage(img, P, headH, sw, sh);
  const strip = (el, bg, fg, rad) => { if (!el || el.hidden) return; const fs = parseFloat(el.style.fontSize) || 14, x0 = P + el.offsetLeft, y0 = headH + el.offsetTop, w0 = el.offsetWidth, h0 = el.offsetHeight;
    g.fillStyle = bg; rrect(g, x0, y0, w0, h0, rad); g.fill();
    const multi = el.classList.contains("tide-strip") && !el.classList.contains("wide"), rows = multi ? [...el.children].map(c => c.textContent) : el.classList.contains("wide") ? [[...el.children].map(c => c.textContent).join(" · ")] : [el.textContent.replace(/\s+/g, " ").trim()];
    const lh = fs * 1.25, top = y0 + h0 / 2 - lh * rows.length / 2 + fs * 0.92;
    rows.forEach((r, i) => { const bold = i === 0 ? r.split(" ")[0] : "", rest = bold ? r.slice(bold.length) : r, y = top + i * lh;
      g.font = `700 ${fs}px ${FONT}`; const bw = bold ? g.measureText(bold).width : 0; g.font = `400 ${fs}px ${FONT}`; const all = bw + g.measureText(rest).width;
      let xx = multi ? x0 + 12 : x0 + w0 / 2 - all / 2;
      if (bold) xx += txt(bold, xx, y, fs, 700, fg); txt(rest, xx, y, fs, 400, fg); }); };
  strip($("streamStrip"), C.stream, C.ink, 12); strip($("ripStrip"), "#C0392B", "#FFFFFF", 12); strip($("tideStrip"), C.tide, C.ink, 14);
  g.restore();
  // Footer: the link, and the data credits the licences ask for.
  const y0 = headH + sh;
  txt("Full forecast:", P, y0 + 24, 14, 700); txt(APP_URL.replace("https://", "").replace(/\/$/, ""), P, y0 + 42, 14, 500);
  txt(BEACH.streams ? "Data: Met Office model via E.U. Copernicus Marine Service" : "Data: E.U. Copernicus Marine Service (Mediterranean models)", P, y0 + 61, 10.5, 400, "#20243FCC");
  txt(BEACH.streams ? "and Open-Meteo.com (Met Office data, CC BY-SA 4.0)." : "and Open-Meteo.com (CC BY 4.0).", P, y0 + 74, 10.5, 400, "#20243FCC");
  txt("A guide, not a guarantee. Always look at the sea yourself.", P, y0 + 87, 10.5, 400, "#20243FCC");
  return await new Promise(ok => cv.toBlob(ok, "image/png"));
}
// Tap Share: build the card and show it; the second tap (a fresh tap, which iPhone needs) opens the share sheet.
$("soundBtn").addEventListener("click", sndToggle); $("soundBtn").hidden = !SOUND;
$("shareBtn").addEventListener("click", async () => {
  $("sheetTitle").textContent = "Share this forecast"; $("sheetBody").innerHTML = `<p class="when">Making the picture…</p>`; $("sheet").hidden = false;
  let blob; try { blob = await shareCard(); } catch (e) { console.warn("share", e); }
  if (!blob) { $("sheetBody").innerHTML = "<p>Sorry, the picture couldn't be made on this device.</p>"; return; }
  const file = new File([blob], `tidal-compass-${BEACH.key}.png`, { type: "image/png" }), url = URL.createObjectURL(blob), T = viewAt();
  const text = `The sea at ${BEACH.place}, ${F_DAY.format(new Date(T))} ${clock(T)}. Full forecast: ${APP_URL}`;
  const can = navigator.canShare?.({ files: [file] });
  $("sheetBody").innerHTML = `<img class="share-img" src="${url}" alt="Today's forecast picture for ${BEACH.place}">` +
    (can ? `<button type="button" class="primary" id="shareGo">Share…</button>` : `<a class="primary share-dl" href="${url}" download="tidal-compass-${BEACH.key}.png">Save picture</a>`);
  $("shareGo")?.addEventListener("click", () => navigator.share({ files: [file], text }).catch(() => {}));
});
// ---------- SeaScan: point the camera at the sea and get a reading of it (William, 20 Dec 2026) ----------
// The photo goes to the SeaScan server (seascan/worker.js), which reads it with Claude next to this forecast.
// Until that server is set up (SEASCAN_URL empty), the sheet shows what the forecast says to look for instead.
// Preview only for now (footer SeaScan tab): open the app with ?seascan=1 (remembered on that phone; ?seascan=0 turns it off).
const SEASCAN_URL = "";
const SEASCAN = (() => { const q = new URLSearchParams(location.search).get("seascan");
  try { if (q === "1") localStorage.setItem("tc-seascan", "1"); if (q === "0") localStorage.removeItem("tc-seascan"); return !!localStorage.getItem("tc-seascan"); } catch { return q === "1"; } })();
const POINTS = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"];
const compassName = b => POINTS[Math.round((((b ?? 0) % 360) + 360) % 360 / 45) % 8];
// What the forecast says about the sea right now, in words: sent with the photo, and the base of the guide below.
function seaNow(T) {
  const hr = hourAt(T), st = streamAt(T), td = tideAt(T), lv = levelAt(T), sea = seaState(hr, st), out = [];
  out.push(`Beach: ${BEACH.name} (${BEACH.place})${BEACH.shore ? ", " + BEACH.shore : ""}, facing ${compassName(BEACH.faces)} (${BEACH.faces}°). Time: ${F_DAY.format(new Date(T))} ${clock(T)}.`);
  if (hr?.k != null) { const off = Math.abs(((hr.from - BEACH.faces + 540) % 360) - 180);
    out.push(`Wind: from the ${compassName(hr.from)}, average ${KN(hr.k)}kn${hr.g != null ? `, gusts ${KN(hr.g)}kn` : ""}, ${off <= 50 ? "onshore" : off >= 112 ? "offshore" : "cross-shore"}.`); }
  if (hr?.x != null) out.push(`Waves: most around ${metres(hr.hs ?? hr.x / 1.8)}, largest up to ${metres(hr.x)}${hr.p != null ? `, period ${Math.round(hr.p)}s` : ""}${hr.d != null ? `, coming from the ${compassName(hr.d)}` : ""}.`);
  if (st) out.push(`Tidal stream: ${streamStage(st, T) === 0 ? "slack water" : `flowing ${sDir(st.north)} (to the ${st.north ? "left" : "right"} looking out to sea), ${stageWord(st, T)}`}, turns in ${until(st.turn - T)}.`);
  else out.push(BEACH.streams ? "Tidal stream: no forecast." : "Tidal stream: almost none at this beach.");
  if (td) out.push(`Tide: ${td.rising ? "rising" : "falling"}, ${td.rising ? "high" : "low"} at ${clock(td.next.t)}${lv != null && td.next.h != null ? `, ${Math.abs(td.next.h - lv).toFixed(1)}m still to ${td.rising ? "rise" : "fall"}` : ""}.${tideWord(T)}`);
  if (sea) out.push(`Forecast sea state: ${sea[1]}.`);
  if (hr?.vis != null) out.push(`Visibility: about ${(hr.vis / 1000).toFixed(hr.vis < 10000 ? 1 : 0)}km.`);
  if (hr?.sea != null) out.push(`Water temperature: about ${Math.round(hr.sea)}°C.`);
  return out.join("\n");
}
// The guide: what the forecast means you should see, and how to check it with your own eyes.
function lookFor(T) {
  const hr = hourAt(T), st = streamAt(T), td = tideAt(T), k = hr?.k != null ? kmh(hr.k) : null, out = [];
  if (k != null) { const s = k < 6 ? "a glassy, mirror-like sea" : k < 12 ? "small ripples, with no foam" : k < 20 ? "small wavelets with glassy crests, and maybe the odd white horse further out"
      : k < 29 ? "small waves with some white horses (whitecaps)" : k < 39 ? "lots of white horses and some spray" : k < 50 ? "bigger waves with white foam crests everywhere and spray off the tops" : "foam blowing across the sea in streaks";
    out.push(`<h3>Wind</h3><p>With ${kn(k)}kn from the ${compassName(hr.from)} you'd expect <b>${s}</b>. More white horses than that means the wind is stronger than forecast; fewer means it's lighter.</p>`); }
  if (hr?.x != null) out.push(`<h3>Waves</h3><p>The biggest waves should be up to <b>${metres(hr.x)}</b>: ${hr.x < 0.3 ? "ankle-high at most" : hr.x < 0.6 ? "about knee-high" : hr.x < 1 ? "about waist-high" : hr.x < 1.5 ? "about chest-high" : "head-high or more"} on an adult. Watch a few minutes, as the big ones come in sets.${hr.p != null ? ` Count the seconds between waves breaking: about <b>${Math.round(hr.p)}s</b> is forecast.` : ""}</p>`);
  if (st) out.push(`<h3>Tidal stream</h3><p>You usually can't see the stream itself. ${st.v < 0.15 ? "It's near <b>slack water</b> now, so there should be little sign of it." : `It should be running <b>${sDir(st.north)}</b> (to your ${st.north ? "left" : "right"} as you look out to sea).`} Look for buoys and moored boats lying to it, water piling up on one side of ${BEACH.key === "deal" ? "the pier legs" : "groynes, posts or rocks"}, and seaweed or foam drifting along the shore.${st.v >= 0.4 && hr?.k != null && hr.k >= 8 ? " Where the wind blows against the stream, the waves get shorter and steeper: wind over tide." : ""}</p>`);
  if (td) out.push(`<h3>Tide</h3><p>The tide is <b>${td.rising ? "rising" : "falling"}</b>, ${td.rising ? "high" : "low"} at <b>${clock(td.next.t)}</b>. Pick a stone or mark at the water's edge and check it again in 10 minutes. ${td.rising ? "The dark wet strip above the waves will be covered as the water comes up." : "A wet strip will appear above the water as it drops."}</p>`);
  return out.join("");
}
// Shrink the photo on the phone first (about 1,300px across) so it sends quickly and costs less to read.
async function shrinkPhoto(file) {
  const bmp = await createImageBitmap(file, { imageOrientation: "from-image" }), s = Math.min(1, 1344 / Math.max(bmp.width, bmp.height));
  const cv = document.createElement("canvas"); cv.width = Math.round(bmp.width * s); cv.height = Math.round(bmp.height * s);
  cv.getContext("2d").drawImage(bmp, 0, 0, cv.width, cv.height); bmp.close?.();
  return cv.toDataURL("image/jpeg", 0.82);
}
const SEASCAN_NOTE = `<p class="draft">SeaScan describes conditions; it doesn't tell you what to do. A photo shows only part of the picture, and what's easy for one person is hard for another: it depends on your experience and skill, how much risk you accept, your fitness and your equipment. In an emergency ${SOS}.</p>`;
function openSeaScan() {
  $("sheetTitle").textContent = "SeaScan";
  $("sheetBody").innerHTML = `<p>Point your camera at the sea, with the waterline and some horizon in the picture, and take a photo. ${SEASCAN_URL ? "Tidal Compass reads it and compares it with the forecast for right now." : "You'll see what the forecast says you should be seeing, so you can compare it with the sea in front of you."}</p>` +
    `<label class="primary sc-take">Take a photo<input type="file" id="scFile" accept="image/*" capture="environment" hidden></label>` +
    (SEASCAN_URL ? `<p class="when">Your photo is sent to be read by Claude (Anthropic's AI) and isn't kept by Tidal Compass.</p>` : `<p class="when">Preview: reading the photo itself is switched on once the SeaScan server is set up.</p>`);
  $("scFile").addEventListener("change", e => { const f = e.target.files?.[0]; if (f) readSeaPhoto(f); });
  $("sheet").hidden = false; $("sheetClose").focus();
}
async function readSeaPhoto(file) {
  const T = Date.now(), body = $("sheetBody");
  let url; try { url = await shrinkPhoto(file); } catch { body.innerHTML = "<p>Sorry, that photo couldn't be opened on this device.</p>"; return; }
  const head = `<img class="share-img" src="${url}" alt="Your photo of the sea"><p class="when">${F_DAY.format(new Date(T))}, ${clock(T)} at ${esc(BEACH.place)}</p>`;
  const again = `<button type="button" class="learn-more" id="scAgain">Take another photo</button>`;
  const done = html => { body.innerHTML = head + html + again + SEASCAN_NOTE; $("scAgain").addEventListener("click", openSeaScan); };
  if (!SEASCAN_URL) return done(`<h3>What the forecast says you should see</h3>${lookFor(T)}`);
  body.innerHTML = head + `<p class="when">Reading the sea…</p>`;
  try {
    const r = await fetch(SEASCAN_URL, { method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ image: url.split(",")[1], forecast: seaNow(T), beach: BEACH.key }) });
    const j = await r.json().catch(() => ({}));
    if (!r.ok || !j.reading) throw new Error(j.error || "SeaScan failed");
    const R = j.reading, p = (h, t) => t ? `<h3>${h}</h3><p>${esc(t)}</p>` : "";
    if (!R.is_sea) return done(`<p>${esc(R.summary)}</p>`);
    const MATCH = { calmer: "The sea looks <b>calmer</b> than forecast.", "as forecast": "The sea looks <b>about as forecast</b>.", rougher: "The sea looks <b>rougher</b> than forecast.", "can't tell": "" };
    done(`<p>${esc(R.summary)} ${MATCH[R.match] ?? ""}</p>` + p("Wind", R.wind) + p("Waves", R.waves) + p("Tidal stream", R.stream) + p("Tide", R.tide) + p("Also", R.other));
  } catch (e) { done(`<p>${esc(e.message === "SeaScan failed" ? "The photo couldn't be read just now." : e.message)} Here's what the forecast says you should see instead.</p>${lookFor(T)}`); }
}
// ---------- Footer tabs: 3D Forecast, SeaScan (hidden for now), Coach Finder (William, 20 Dec 2026) ----------
// The SeaScan tab opens SeaScan; it shows only with ?seascan=1 while it's being developed.
// ---------- Coach Finder (William, 20 Dec 2026) ----------
// Pick an activity (same chips, same order as the Planning Assistant), then coach cards, closest first.
// Each card: photo, name, distance and a Profile button; the profile has more photos, a bio, reviews and links.
// Listings are opt-in, so until coaches sign up this is a PREVIEW with made-up sample coaches, only with ?coaches=1
// (remembered on that phone; ?coaches=0 turns it off). Everyone else sees the "coming soon" card.
const COACH_PREVIEW = (() => { const q = new URLSearchParams(location.search).get("coaches");
  try { if (q === "1") localStorage.setItem("tc-coaches", "1"); if (q === "0") localStorage.removeItem("tc-coaches"); return !!localStorage.getItem("tc-coaches"); } catch { return q === "1"; } })();
let coachAct = act, coachFrom = null, coachOpen = null;   // coachFrom = the person's own location once they share it
// Unclaimed listings show only public facts (name, town, activities, website); photos, bio and reviews only once the
// coach claims their listing. Featured (paid) listings are always claimed. Made-up sample coaches, placed around whichever beach is shown (dx, dy in km east and north of it).
const SAMPLE_COACHES = [
  { id: 1, claimed: true, town: "Sample Bay", name: "Alex Marlow", org: "Sample Sea School", acts: ["swim", "sup", "kayak"], dx: 1.2, dy: 0.8, hue: 198, featured: true, rating: 4.9, n: 23 },
  { id: 2, claimed: false, town: "Sample Harbour", name: "Jo Pembury", org: "Independent coach", acts: ["swim"], dx: -0.6, dy: -1.1, hue: 210, rating: 5.0, n: 11 },
  { id: 3, claimed: true, town: "Sample Sands", name: "Sam Fairlight", org: "Sample Paddle Co.", acts: ["sup", "kayak"], dx: 3.5, dy: -2.2, hue: 185, rating: 4.7, n: 38 },
  { id: 4, claimed: false, town: "Sample Point", name: "Chris Westcott", org: "Sample Sailing Club", acts: ["sail", "sup", "boat"], dx: -4.8, dy: 6.1, hue: 220, rating: 4.8, n: 17 },
  { id: 5, claimed: true, town: "Sample Cove", name: "Riley Hythe", org: "Sample Dive Centre", acts: ["dive", "swim", "boat"], dx: 8.2, dy: 9.5, hue: 205, featured: true, rating: 4.6, n: 29 },
  { id: 6, claimed: false, town: "Sample Haven", name: "Morgan Sandwich", org: "Independent coach", acts: ["kayak", "sail"], dx: -11.4, dy: 3.0, hue: 192, rating: 4.9, n: 8 },
  { id: 7, claimed: true, town: "Sample Head", name: "Taylor Kingsdown", org: "Sample Surf School", acts: ["surf", "sup", "swim"], dx: 14.0, dy: 15.2, hue: 200, featured: true, rating: 4.8, n: 52 },
  { id: 8, claimed: false, town: "Sample Ness", name: "Jamie Ness", org: "Independent coach", acts: ["surf", "dive", "boat"], dx: -18.5, dy: -9.0, hue: 215, rating: 4.5, n: 6 },
  { id: 9, claimed: false, town: "Sample Rocks", name: "Pat Rockley", org: "Sample Angling Guides", acts: ["fish", "walk"], dx: 6.4, dy: 5.2, hue: 215, rating: 4.5, n: 6 },
];
const BIO = { swim: "open water swimming, from first dips to longer sea swims", sup: "paddleboarding, from first strokes to sea trips", kayak: "sea kayaking, from sheltered bays to coastal journeys",
  sail: "dinghy sailing, from first sails to racing", dive: "scuba diving, from try-dives to advanced courses", surf: "surfing, from foam boards to green waves", boat: "powerboat handling and passage planning",
  walk: "guided coastal walks, from rock pools to cliff paths", fish: "sea angling, from first casts off the beach to rock and boat fishing" };
const REVIEWS = [["Really clear about how the tide and streams work here.", 5], ["Patient, friendly and well organised.", 5], ["Great session, learned a lot about reading the sea.", 4]];
const coachKm = c => { const o = coachFrom ?? SPOT, lat = SPOT.lat + c.dy / 111.2, lon = SPOT.lon + c.dx / (111.2 * Math.cos(SPOT.lat * Math.PI / 180));
  const r = Math.PI / 180, a = Math.sin((lat - o.lat) * r / 2) ** 2 + Math.cos(o.lat * r) * Math.cos(lat * r) * Math.sin((lon - o.lon) * r / 2) ** 2; return 12742 * Math.asin(Math.sqrt(a)); };
const kmText = km => km < 10 ? km.toFixed(1) + "km" : Math.round(km) + "km";
// Placeholder pictures (drawn, not photos): a head-and-shoulders portrait, and simple sea scenes for the profile.
const coachPhoto = (c, size) => `<svg class="coach-photo" width="${size}" height="${size}" viewBox="0 0 64 64" role="img" aria-label="Sample photo of ${esc(c.name)}"><defs><linearGradient id="cg${c.id}-${size}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="hsl(${c.hue},70%,78%)"/><stop offset="1" stop-color="hsl(${c.hue},60%,48%)"/></linearGradient></defs><rect width="64" height="64" rx="14" fill="url(#cg${c.id}-${size})"/><circle cx="32" cy="25" r="11" fill="#0C285A"/><path d="M10 64c2-14 11-21 22-21s20 7 22 21z" fill="#0C285A"/></svg>`;
// No photo yet (an unclaimed listing): the coach's activity icon over a little map of where they teach, in the
// map strip's style (sea at the top, sand below, navy coastline). Only ever the beach or town they teach at, never
// a home address (many coaches are sole traders). Their own photo replaces it once they claim the listing.
const ACT_ICON = {
  swim: '<circle cx="16" cy="9" r="2.6"/><path d="M5 14.5c3-3 6.5-3.6 10-1.6"/><path d="M3 19c2.2 0 2.2-1.4 4.5-1.4S9.8 19 12 19s2.3-1.4 4.5-1.4S18.8 19 21 19"/>',
  sup: '<circle cx="12" cy="4.6" r="2.2"/><path d="M12 7v6.5M12 13.5l-2.2 4M12 13.5l2.2 4M12 9l3.4 1.6M17.5 3.5l-3 16"/><path d="M4 19.5h16"/>',
  kayak: '<path d="M3 15c5 3 13 3 18 0-5-2-13-2-18 0z"/><path d="M5 7.5l14 9"/><path d="M4 6l2.5 1.6-1 1.5L3 7.5zM20 16.4l-2.5-1.6 1-1.5L21 15z"/><circle cx="12" cy="10.2" r="1.8"/>',
  sail: '<path d="M12 3v13M12 3l7 12h-7M12 6l-6 9h6"/><path d="M4 17.5h16l-2 3H6z"/>',
  dive: '<path d="M4 9.5h16v5a2 2 0 0 1-2 2h-3l-2-2.2h-2l-2 2.2H6a2 2 0 0 1-2-2z"/><circle cx="19" cy="4.5" r="1.3"/><circle cx="16" cy="3.2" r=".9"/>',
  surf: '<path d="M3 17c2-6 7-10 13-10 3 0 5 2 5 4-2-1-4-.5-5 1 2 0 3 1 3 2"/><path d="M6 20.5l12-12"/>',
  boat: '<path d="M3 15.5h18l-2.5 4h-13z"/><path d="M7 15.5V11h7l3 4.5M9.5 11V8h3"/>' };
const mapTile = (c, w, h, actKey, round = 14) => {
  const r = n => { const x = Math.sin(c.id * 9301 + n * 49297) * 233280; return x - Math.floor(x); };   // the same coast each time for each coach
  const shore = h * 0.6, pts = Array.from({ length: 7 }, (_, i) => [w * i / 6, shore + (r(i) - 0.5) * h * 0.22]);
  const coast = pts.map(([x, y], i) => (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("");
  const pin = [w * (0.45 + r(9) * 0.25), shore + (r(4) - 0.5) * h * 0.08 + h * 0.06], ic = Math.min(w, h) * (w > 120 ? 0.32 : 0.46);
  const icon = ACT_ICON[actKey] ?? ACT_ICON.swim, sea = WATER[1], g = `mt${c.id}-${w}`;
  return `<svg class="coach-photo map-tile" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-label="${esc(ACTS_ALL[actKey] ?? "Activity")} coach at ${esc(c.town)}, on a map">` +
    `<defs><linearGradient id="${g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${sea[0]}"/><stop offset=".65" stop-color="${sea[1]}"/><stop offset="1" stop-color="${sea[2]}"/></linearGradient><clipPath id="${g}c"><rect width="${w}" height="${h}" rx="${round}"/></clipPath></defs>` +
    `<g clip-path="url(#${g}c)"><rect width="${w}" height="${h}" fill="url(#${g})"/><path d="${coast}L${w} ${h}L0 ${h}Z" fill="${C.sand}"/><path d="${coast}" fill="none" stroke="${C.ink}" stroke-width="1.2"/>` +
    `<path d="M${pin[0]} ${pin[1]}c-4-5-6-7-6-10a6 6 0 0 1 12 0c0 3-2 5-6 10z" fill="${C.ink}" stroke="#fff" stroke-width="1.2"/><circle cx="${pin[0]}" cy="${pin[1] - 10}" r="2.2" fill="#fff"/></g>` +
    `<g transform="translate(${(w > 120 ? 10 : 4)} ${(w > 120 ? 10 : 4)}) scale(${ic / 24})"><circle cx="12" cy="12" r="12" fill="${C.swell}"/><g transform="translate(3.6 3.6) scale(.7)" fill="none" stroke="${C.stream}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">${icon}</g></g></svg>`; };
const tileAct = c => c.acts.includes(coachAct) ? coachAct : c.acts[0];
const initials = (c, size) => `<svg class="coach-photo" width="${size}" height="${size}" viewBox="0 0 64 64" aria-hidden="true"><rect width="64" height="64" rx="14" fill="#FFFFFF8C" stroke="#20243F33"/><text x="32" y="40" text-anchor="middle" font-size="22" font-weight="700" fill="#20243F" font-family="-apple-system, Helvetica, Arial, sans-serif">${esc(c.name.split(" ").map(w => w[0]).join(""))}</text></svg>`;
const seaPic = (c, i) => `<svg class="coach-pic" viewBox="0 0 120 80" role="img" aria-label="Sample photo"><rect width="120" height="80" fill="hsl(${c.hue + i * 12},65%,${80 - i * 6}%)"/><rect y="34" width="120" height="46" fill="hsl(${c.hue + i * 8},60%,${42 + i * 4}%)"/><path d="M0 50q15-6 30 0t30 0 30 0 30 0" stroke="#fff" stroke-opacity=".6" stroke-width="2" fill="none"/><path d="M0 64q15-6 30 0t30 0 30 0 30 0" stroke="#fff" stroke-opacity=".4" stroke-width="2" fill="none"/>${i === 1 ? '<circle cx="86" cy="18" r="8" fill="#FFD700"/>' : ""}</svg>`;
const stars = n => "★★★★★".slice(0, Math.round(n)) + "☆☆☆☆☆".slice(0, 5 - Math.round(n));
function coachList() {
  const list = SAMPLE_COACHES.filter(c => c.acts.includes(coachAct)).map(c => ({ ...c, km: coachKm(c) })).sort((a, b) => a.km - b.km);
  const f = list.find(c => c.featured && c.claimed);   // one paid Featured spot at the top, clearly labelled; the rest closest first
  return f ? [f, ...list.filter(c => c !== f)] : list;
}
function renderCoach() {
  $("coachSub").textContent = COACH_PREVIEW ? `A list of independent coaches, clubs and schools, closest to ${coachFrom ? "you" : BEACH.name} first` : `Qualified coaches, clubs and schools near ${BEACH.name}`;
  if (!ACTS[coachAct]) coachAct = Object.keys(ACTS)[0];
  $("coachChips").innerHTML = Object.entries(ACTS).map(([k, n]) => `<button type="button" class="chip${k === coachAct ? " on" : ""}" data-act="${k}" aria-pressed="${k === coachAct}">${n}</button>`).join("");
  $("coachChips").querySelectorAll("[data-act]").forEach(b => b.addEventListener("click", () => { coachAct = b.dataset.act; coachOpen = null; renderCoach(); }));
  $("coachChips").hidden = !!coachOpen;
  if (!COACH_PREVIEW) { $("coachCard").className = "plan-card coach-card";
    $("coachCard").innerHTML = `<h3>Coming soon</h3><p>We're building a community of watersports coaches, clubs and schools across the UK and Ireland. Each one is checked first, and listed only with their agreement.</p>` +
      `<p>A good coach is the quickest way to learn how the tide, streams, wind and waves behave at your beach.</p>` +
      `<h3>Are you a coach or a school?</h3><p>You'll be able to ask to be listed here before the app launches.</p>` +
      `<p class="draft">Preview for the beta: no listings yet.</p>`; return; }
  $("coachCard").className = "coach-list";
  const banner = `<p class="coach-sample">Preview with made-up sample coaches. They aren't real people or businesses.</p>`;
  if (coachOpen) { const c = SAMPLE_COACHES.find(x => x.id === coachOpen), km = coachKm(c);
    const back = `<button type="button" class="coach-back" id="coachBack">‹ All ${esc(ACTS[coachAct].toLowerCase())} coaches</button>`;
    if (!c.claimed) { $("coachCard").innerHTML = banner + back +
      `<div class="coach-head">${mapTile(c, 88, 88, tileAct(c))}<div><h2>${esc(c.name)}</h2><p>${esc(c.org)}</p><p class="coach-meta">${esc(c.town)} · ${kmText(km)} away</p></div></div>` +
      `<h3>Where they teach</h3><div class="coach-map">${mapTile(c, 340, 130, tileAct(c), 12)}</div><p class="coach-meta">${esc(c.town)}, ${kmText(km)} away. The map shows the beach or town they teach at, not a home address.</p>` +
      `<p><b>Activities:</b> ${c.acts.map(a => ACTS_ALL[a]).filter(Boolean).join(", ")}</p><div class="coach-links"><span>Website</span></div>` +
      `<h3>Is this you?</h3><p>This listing shows only information the coach publishes themselves. Claim it to add your own photo, a bio and reviews, or ask for it to be removed.</p>` +
      `<p class="draft">Sample listing. Tidal Compass lists coaches; it doesn't vouch for them, so check their qualifications and insurance.</p>`;
      $("coachBack").addEventListener("click", () => { coachOpen = null; renderCoach(); scrollTo(0, 0); }); return; }
    $("coachCard").innerHTML = banner + back +
      `<div class="coach-head">${coachPhoto(c, 88)}<div><h2>${esc(c.name)}</h2><p>${esc(c.org)}</p><p class="coach-meta">${kmText(km)} away · <span class="coach-stars" aria-label="${c.rating} out of 5">${stars(c.rating)}</span> ${c.rating.toFixed(1)} (${c.n})</p></div></div>` +
      `<div class="coach-pics">${[0, 1, 2].map(i => seaPic(c, i)).join("")}</div>` +
      `<h3>About</h3><p>${esc(c.name.split(" ")[0])} coaches ${c.acts.map(a => BIO[a]).filter(Boolean).slice(0, 2).join(", and ")}. Sessions for individuals, families and groups, all year round.</p>` +
      `<p><b>Activities:</b> ${c.acts.map(a => ACTS_ALL[a]).filter(Boolean).join(", ")}</p>` +
      `<h3>Reviews</h3>` + REVIEWS.map(([t, s]) => `<p class="coach-review"><span class="coach-stars" aria-label="${s} out of 5">${stars(s)}</span><br>“${esc(t)}”</p>`).join("") +
      `<h3>Links</h3><div class="coach-links"><span>Website</span><span>Instagram</span><span>Facebook</span></div>` +
      `<p class="draft">Sample profile: the links don't go anywhere. Coaches will write their own profiles. Tidal Compass lists coaches; it doesn't vouch for them, so check their qualifications and insurance.</p>`;
    $("coachBack").addEventListener("click", () => { coachOpen = null; renderCoach(); scrollTo(0, 0); }); return; }
  const list = coachList();
  $("coachCard").innerHTML = banner + (list.length ? list.map((c, i) => `<div class="coach-item${c.featured && i === 0 ? " feat" : ""}">${c.featured && i === 0 ? '<span class="coach-feat">Featured (paid)</span>' : ""}` +
      `${c.claimed ? coachPhoto(c, 64) : mapTile(c, 64, 64, tileAct(c))}<div class="coach-txt"><b>${esc(c.name)}</b><span>${esc(c.org)}</span><span class="coach-meta">${esc(c.town)} · ${kmText(c.km)} away${c.claimed ? ` · <span class="coach-stars" aria-hidden="true">★</span> ${c.rating.toFixed(1)}` : ""}</span></div>` +
      `<button type="button" class="coach-profile" data-coach="${c.id}">Profile</button></div>`).join("")
      : `<p>No ${esc(ACTS[coachAct].toLowerCase())} coaches listed near here yet.</p>`) +
    (coachFrom ? "" : `<button type="button" class="learn-more" id="coachNear">Sort by distance from me</button>`) +
    (REVIEWS_PREVIEW ? `<button type="button" class="learn-more" id="coachRev">Preview the review pop-up</button>` : "");
  $("coachCard").querySelectorAll("[data-coach]").forEach(b => b.addEventListener("click", () => { coachOpen = +b.dataset.coach; renderCoach(); scrollTo(0, 0); }));
  $("coachRev")?.addEventListener("click", () => openReviewPrompt("coach"));
  $("coachNear")?.addEventListener("click", () => navigator.geolocation?.getCurrentPosition(p => { coachFrom = { lat: p.coords.latitude, lon: p.coords.longitude }; renderCoach(); }, () => {}, { maximumAge: 600000, timeout: 10000 }));
}
// ---------- Kit Store (William, 20 Dec 2026) ----------
// Same pattern as Coach Finder: pick an activity, then one card per brand selling kit for it, A to Z.
// Brands pay to be featured (about £100 a month, sales plan): a paid card is pinned at the top and labelled
// "Featured (paid)"; links go straight to the brand's own website (no affiliate links), and nothing claims to keep you safe.
// PREVIEW with made-up sample brands, only with ?kit=1 (remembered; ?kit=0 turns it off). Everyone else sees "coming soon".
const KIT_PREVIEW = (() => { const q = new URLSearchParams(location.search).get("kit");
  try { if (q === "1") localStorage.setItem("tc-kit", "1"); if (q === "0") localStorage.removeItem("tc-kit"); return !!localStorage.getItem("tc-kit"); } catch { return q === "1"; } })();
let kitAct = act;
const SAMPLE_BRANDS = [
  { name: "Anchorline (sample)", hue: 205, acts: ["sail", "kayak", "sup", "boat"], what: "Buoyancy aids, deck shoes and dry bags." },
  { name: "Bluewater Gear (sample)", hue: 195, acts: ["swim", "sup", "kayak", "surf"], what: "Wetsuits, swim caps and tow floats.", featured: true },
  { name: "Coastline Paddle (sample)", hue: 185, acts: ["sup", "kayak"], what: "Boards, paddles and leashes for touring and beginners." },
  { name: "Deepline Dive (sample)", hue: 220, acts: ["dive"], what: "Masks, fins, regulators and dive computers." },
  { name: "Groundswell Boards (sample)", hue: 200, acts: ["surf"], what: "Surfboards, fins and wax." },
  { name: "Rockpool Tackle (sample)", hue: 200, acts: ["fish"], what: "Beach and rock rods, reels, rigs and bait." },
  { name: "Saltmarsh Swim (sample)", hue: 190, acts: ["swim"], what: "Swimsuits, goggles, gloves and boots for cold water." },
  { name: "Tidewear (sample)", hue: 210, acts: ["swim", "sup", "kayak", "sail", "dive", "surf", "boat", "walk", "fish"], what: "Changing robes, warm layers and hats." },
  { name: "Westerly Sails (sample)", hue: 215, acts: ["sail", "boat"], what: "Sailing jackets, salopettes and gloves." },
];
const brandLogo = b => `<svg class="coach-photo" width="64" height="64" viewBox="0 0 64 64" role="img" aria-label="Sample logo for ${esc(b.name)}"><rect width="64" height="64" rx="14" fill="hsl(${b.hue},60%,30%)"/><text x="32" y="41" text-anchor="middle" font-size="26" font-weight="700" fill="#9FE4FF" font-family="-apple-system, Helvetica, Arial, sans-serif">${esc(b.name[0])}</text></svg>`;
function renderKit() {
  if (!ACTS[kitAct]) kitAct = Object.keys(ACTS)[0];
  $("kitSub").textContent = KIT_PREVIEW ? `A list of brands selling ${ACTS[kitAct].toLowerCase()} kit, A to Z` : "Brands selling kit for your activity";
  $("kitChips").innerHTML = Object.entries(ACTS).map(([k, n]) => `<button type="button" class="chip${k === kitAct ? " on" : ""}" data-act="${k}" aria-pressed="${k === kitAct}">${n}</button>`).join("");
  $("kitChips").querySelectorAll("[data-act]").forEach(b => b.addEventListener("click", () => { kitAct = b.dataset.act; renderKit(); }));
  if (!KIT_PREVIEW) { $("kitCard").className = "plan-card coach-card";
    $("kitCard").innerHTML = `<h3>Coming soon</h3><p>Brands that make and sell kit for swimming, paddling, sailing, diving and surfing, all in one place, with links straight to their own shops.</p>` +
      `<h3>Are you a brand?</h3><p>You'll be able to ask to be listed here before the app launches.</p><p class="draft">Preview for the beta: no brands yet.</p>`; return; }
  $("kitCard").className = "coach-list";
  const all = SAMPLE_BRANDS.filter(b => b.acts.includes(kitAct)).sort((a, b) => a.name.localeCompare(b.name, "en-GB")), f = all.find(b => b.featured);
  const list = f ? [f, ...all.filter(b => b !== f)] : all;
  $("kitCard").innerHTML = `<p class="coach-sample">Preview with made-up sample brands. They aren't real businesses.</p>` + list.map((b, i) =>
    `<div class="coach-item${b.featured && i === 0 ? " feat" : ""}">${b.featured && i === 0 ? '<span class="coach-feat">Featured (paid)</span>' : ""}${brandLogo(b)}` +
    `<div class="coach-txt"><b>${esc(b.name)}</b><span>${esc(b.what)}</span></div><span class="coach-profile kit-shop" aria-disabled="true">Shop</span></div>`).join("") +
    `<p class="draft">Sample cards: the Shop buttons don't go anywhere yet. Each will open the brand's own website. Tidal Compass doesn't sell kit or earn from what you buy.</p>` +
    (REVIEWS_PREVIEW ? `<button type="button" class="learn-more" id="kitRev">Preview the review pop-up</button>` : "");
  $("kitRev")?.addEventListener("click", () => openReviewPrompt("kit"));
}
// ---------- In-app reviews (William's idea, 20 Dec 2026): PREVIEW only, ?reviews=1 ----------
// An occasional prompt asks whether you've used kit from, or had a session with, ANY listed brand or coach for your
// activity: every one, A to Z, paying or not (asking only about paying brands would skew reviews: UK DMCC Act 2024).
// Star rating + optional text + a "this is my own experience, no connection" declaration. Every review is checked
// and published good or bad. Nothing is sent anywhere in the preview: reviews will need a small server (not built).
const REVIEWS_PREVIEW = (() => { const q = new URLSearchParams(location.search).get("reviews");
  try { if (q === "1") localStorage.setItem("tc-reviews", "1"); if (q === "0") localStorage.removeItem("tc-reviews"); return !!localStorage.getItem("tc-reviews"); } catch { return q === "1"; } })();
const REVIEW_RULES = `<h3>How reviews are checked</h3><p>Anyone can leave a review after signing in, about any coach or brand listed here, paid or not. We check every review before it appears and publish good and bad ones alike. We remove reviews only if they're fake, offensive, about something else, or break the law, and we never take payment to change, remove or move reviews. Coaches and brands can reply publicly. Featured (paid) listings get no say over their reviews.</p>`;
function openReviewPrompt(kind) {
  const list = kind === "kit" ? SAMPLE_BRANDS.filter(b => b.acts.includes(kitAct)).map(b => b.name).sort((a, b) => a.localeCompare(b, "en-GB"))
    : SAMPLE_COACHES.filter(c => c.claimed && c.acts.includes(coachAct)).sort((a, b) => a.name.localeCompare(b.name, "en-GB")).map(c => c.name);
  const actName = ACTS[kind === "kit" ? kitAct : coachAct].toLowerCase(), picked = new Set();
  $("sheetTitle").textContent = "Quick review";
  const step1 = () => { $("sheetBody").innerHTML = `<p>${kind === "kit" ? `Have you used ${actName} kit from any of these brands?` : `Have you had a ${actName} session with any of these coaches?`} Pick any you'd like to review.</p>` +
      `<div class="chips rev-pick">${list.map((n, i) => `<button type="button" class="chip${picked.has(i) ? " on" : ""}" data-i="${i}" aria-pressed="${picked.has(i)}">${esc(n)}</button>`).join("")}</div>` +
      `<button type="button" class="primary" id="revNext"${picked.size ? "" : " disabled"}>Next</button><button type="button" class="learn-more" id="revSkip">Not now</button>` +
      `<p class="draft">Preview: nothing is sent or saved. Everyone is asked about all the ${kind === "kit" ? "brands" : "coaches"} for their activity, in A to Z order, not just featured ones.</p>`;
    $("sheetBody").querySelectorAll("[data-i]").forEach(b => b.addEventListener("click", () => { const i = +b.dataset.i; picked.has(i) ? picked.delete(i) : picked.add(i); step1(); }));
    $("revSkip").addEventListener("click", () => { $("sheet").hidden = true; });
    $("revNext").addEventListener("click", () => step2([...picked].sort((a, b) => a - b), 0)); };
  const step2 = (ids, k) => { const name = list[ids[k]]; let stars = 0;
    $("sheetBody").innerHTML = `<p class="when">${ids.length > 1 ? `${k + 1} of ${ids.length}` : ""}</p><h3 class="rev-name">${esc(name)}</h3>` +
      `<div class="rev-stars" role="radiogroup" aria-label="Your rating">${[1, 2, 3, 4, 5].map(n => `<button type="button" role="radio" aria-checked="false" aria-label="${n} star${n > 1 ? "s" : ""}" data-n="${n}">☆</button>`).join("")}</div>` +
      `<label class="rev-label" for="revText">Anything to add? (optional)</label><textarea id="revText" maxlength="500" rows="4" placeholder="${kind === "kit" ? "What did you like, or not?" : "How was your session?"}"></textarea>` +
      `<label class="rev-check"><input type="checkbox" id="revOwn"> This is my own experience, and I'm not connected to ${kind === "kit" ? "this brand" : "this coach"} or paid to review.</label>` +
      `<button type="button" class="primary" id="revSend" disabled>Send review</button>` + REVIEW_RULES;
    const ok = () => { $("revSend").disabled = !(stars && $("revOwn").checked); };
    $("sheetBody").querySelectorAll("[data-n]").forEach(b => b.addEventListener("click", () => { stars = +b.dataset.n;
      $("sheetBody").querySelectorAll("[data-n]").forEach(x => { const on = +x.dataset.n <= stars; x.textContent = on ? "★" : "☆"; x.classList.toggle("on", on); x.setAttribute("aria-checked", +x.dataset.n === stars); }); ok(); }));
    $("revOwn").addEventListener("change", ok);
    $("revSend").addEventListener("click", () => k + 1 < ids.length ? step2(ids, k + 1) : done()); };
  const done = () => { $("sheetBody").innerHTML = `<p><b>Thank you.</b> Your review will appear once it's been checked, usually within 2 days.</p>` + REVIEW_RULES + `<p class="draft">Preview: nothing was sent.</p>`; };
  step1(); $("sheet").hidden = false; $("sheetClose").focus();
}
function showView(v) {
  if (v === "camera") { openSeaScan(); return; }
  $("app").hidden = v !== "forecast"; $("coachView").hidden = v !== "coach"; $("kitView").hidden = v !== "kit";
  document.querySelectorAll("#tabbar .tab").forEach(t => { const on = t.dataset.view === v; t.classList.toggle("on", on); if (on) t.setAttribute("aria-current", "page"); else t.removeAttribute("aria-current"); });
  if (v === "coach") renderCoach();
  else if (v === "kit") renderKit();
  else dispatchEvent(new Event("resize"));   // the scene and map redraw at their real size once visible again
  scrollTo(0, 0);
}
$("tabbar").addEventListener("click", e => { const t = e.target.closest("[data-view]"); if (t) showView(t.dataset.view); });
if (SEASCAN) $("tabCamera").hidden = false;
// ---------- Beach search (beta: the checked beaches) ----------
// Picking another beach reloads the page for it (?beach=), and it's remembered for next time.
function listBeaches() {
  const q = $("finderInput").value.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
  const hits = Object.values(BEACHES).filter(b => !q || (b.label + " " + b.place + " " + b.area + " " + b.key).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").includes(q));
  $("finderList").innerHTML = hits.map(b => `<li><button type="button" data-beach="${b.key}"><span>${esc(b.label)}</span><small>${b === BEACH ? "Selected" : ""}</small></button></li>`).join("");
  $("finderNote").textContent = hits.length ? "More beaches are coming. Each one is checked against local knowledge before it's added."
    : "That beach isn't in the beta yet. More beaches are coming once they're checked.";
  $("finderList").querySelectorAll("[data-beach]").forEach(b => b.addEventListener("click", () => { $("finder").hidden = true; const k = b.dataset.beach;
    if (k === BEACH.key) return; try { localStorage.setItem("tc-beach", k); } catch {}
    if (LIVE_SITE) { location.href = PAGE(k); return; }
    const u = new URLSearchParams(location.search); u.set("beach", k); location.href = location.pathname + "?" + u; }));
}
// The page shows the chosen beach's name.
$("placeName").textContent = BEACH.name; $("searchBtn").setAttribute("aria-label", `Location: ${BEACH.name}. Search for a beach`);
$("scene").setAttribute("aria-label", "Sea at " + BEACH.place); document.title = "Tidal Compass · " + BEACH.name;
if (!BEACH.bigTide) $("status").textContent = `Loading the ${BEACH.name} forecast…`;
$("searchBtn").addEventListener("click", () => { $("finderInput").value = ""; listBeaches(); $("finder").hidden = false; $("finderInput").focus(); });
$("finderInput").addEventListener("input", listBeaches);
$("finderClose").addEventListener("click", () => { $("finder").hidden = true; });
$("finder").addEventListener("click", e => { if (e.target.id === "finder") $("finder").hidden = true; });

// ---------- Date and time picker: two dials, Date and Time, like a calendar ----------
const ROW = 44;
let pick = null; // { days: [{key, label, hours: [{t, h, ok}]}], d, h }
const F_HOUR = fmt({ hour: "2-digit", hourCycle: "h23" });
function slotsFrom() {
  const start = Math.floor(Date.now() / HOUR) * HOUR, end = lastT(), days = [];
  for (let t = start; t <= end; t += HOUR) { const key = dayKey(t); let d = days.find(x => x.key === key); if (!d) days.push(d = { key, t, hours: [] }); d.hours.push({ t, h: +F_HOUR.format(new Date(t)) }); }
  const today = dayKey(start), tomorrow = dayKey(start + DAY);
  days.forEach(d => d.label = d.key === today ? "Today" : d.key === tomorrow ? "Tomorrow" : F_DAY.format(new Date(d.t)));
  return days;
}
const fillDial = (el, items, on) => { el.innerHTML = items.map((x, i) => `<div role="option" data-i="${i}" class="${x.off ? "off" : ""}${i === on ? " on" : ""}" aria-selected="${i === on}">${esc(x.label)}</div>`).join(""); el.scrollTop = on * ROW; };
const timeItems = () => { const d = pick.days[pick.d], first = d.hours[0].h; return Array.from({ length: 24 }, (_, h) => ({ label: d.key === pick.days[0].key && h === first ? "Now" : String(h).padStart(2, "0") + ":00", off: !d.hours.some(x => x.h === h) })); };
const nearestOn = (items, i) => { for (let k = 0; k < 24; k++) for (const j of [i + k, i - k]) if (items[j] && !items[j].off) return j; return i; };
function drawTimes() { const items = timeItems(); pick.h = nearestOn(items, pick.h); fillDial($("dialTime"), items, pick.h); }
function setTab(time) { $("tabDate").setAttribute("aria-selected", !time); $("tabTime").setAttribute("aria-selected", time); $("dialDate").hidden = time; $("dialTime").hidden = !time; if (time) drawTimes(); }
function openPicker(time) {
  if (!D) return;
  const days = slotsFrom(), T = sel ?? Date.now();
  pick = { days, d: Math.max(0, days.findIndex(d => d.key === dayKey(T))), h: +F_HOUR.format(new Date(T)) };
  const last = days[days.length - 1];
  $("pickerNote").textContent = "The forecast runs to " + last.label + " " + clock(last.hours[last.hours.length - 1].t) + ". Stream and tide forecasts are less certain further ahead.";
  $("picker").hidden = false; setTab(false);
  fillDial($("dialDate"), days.map(d => ({ label: d.label })), pick.d);
  if (time) setTab(true); (time ? $("tabTime") : $("tabDate")).focus();
}
// A dial settles on the row under the band: snap, skip greyed hours, mark it.
const settle = (el, isTime) => { let i = Math.round(el.scrollTop / ROW); const n = el.children.length; i = Math.max(0, Math.min(n - 1, i));
  if (isTime) { const items = timeItems(), j = nearestOn(items, i); if (j !== i) { el.scrollTo({ top: j * ROW, behavior: "smooth" }); i = j; } pick.h = i; }
  else if (pick.d !== i) { pick.d = i; }
  [...el.children].forEach((c, k) => { c.classList.toggle("on", k === i); c.setAttribute("aria-selected", k === i); }); };
for (const [id, isTime] of [["dialDate", false], ["dialTime", true]]) { const el = $(id); let timer;
  el.addEventListener("scroll", () => { clearTimeout(timer); timer = setTimeout(() => settle(el, isTime), 110); });
  el.addEventListener("click", e => { const r = e.target.closest("[data-i]"); if (r) el.scrollTo({ top: +r.dataset.i * ROW, behavior: "smooth" }); });
  el.addEventListener("keydown", e => { if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); el.scrollBy({ top: e.key === "ArrowDown" ? ROW : -ROW, behavior: "smooth" }); } }); }
$("tabDate").addEventListener("click", () => setTab(false));
$("tabTime").addEventListener("click", () => setTab(true));
// The arrows: a day or an hour either way, kept within now and the end of the forecast.
const go = t => { const h0 = Math.floor(Date.now() / HOUR) * HOUR, end = Math.floor(lastT() / HOUR) * HOUR; sel = t <= h0 ? null : Math.min(t, end); render(); };
const base = () => sel ?? Math.floor(Date.now() / HOUR) * HOUR;
$("dayPrev").addEventListener("click", () => go(base() - DAY));
$("dayNext").addEventListener("click", () => go(base() + DAY));
$("hourPrev").addEventListener("click", () => go(base() - HOUR));
$("hourNext").addEventListener("click", () => go(base() + HOUR));
$("dayVal").addEventListener("click", () => openPicker(false));
$("hourVal").addEventListener("click", () => openPicker(true));
$("pickerDone").addEventListener("click", () => { const d = pick.days[pick.d], slot = d.hours.find(x => x.h === pick.h) ?? d.hours[0];
  sel = slot.t <= Date.now() ? null : slot.t; $("picker").hidden = true; render(); });
$("picker").addEventListener("click", e => { if (e.target.id === "picker") $("picker").hidden = true; });

// ---------- Wiring ----------
let busy = false;
async function refresh() {
  if (busy) return; busy = true; 
  try { await load(); render(); loadWaves().then(render).then(extend).then(render).catch(e => console.warn("waves/extend", e)); }
  catch (e) { console.warn(e); if (!D) { $("status").textContent = "Can't reach the forecast right now. Check your signal and tap refresh."; $("status").hidden = false; } }
  finally { busy = false; }
}
$("nowBtn").addEventListener("click", () => { sel = null; render(); if (!D || Date.now() - D.at > 15 * 60000) refresh(); });
document.querySelectorAll("[data-lesson]").forEach(b => b.addEventListener("click", () => openReading(b.dataset.lesson)));
$("sheetClose").addEventListener("click", () => { $("sheet").hidden = true; });
$("sheet").addEventListener("click", e => { if (e.target.id === "sheet") $("sheet").hidden = true; });
const showDisc = () => { if (matchMedia("(display-mode: standalone)").matches || navigator.standalone) $("installTip").hidden = true; $("disclaimer").hidden = false; $("discOk").focus(); };
$("discOk").addEventListener("click", () => { $("disclaimer").hidden = true; try { localStorage.setItem("tc-disclaimer", "1"); } catch {} floodStart(); });
// The menu (top left): the less-used pages.
const INFO = {
  data: ["Data sources", BEACH.noaa ? `<p><b>Tide:</b> NOAA tide predictions for station 8658163, Wrightsville Beach (Johnnie Mercer's Pier), from the NOAA Center for Operational Oceanographic Products and Services. Heights are above Mean Lower Low Water (MLLW), the chart datum used on US charts. If NOAA can't be reached, sea level comes from Open-Meteo.</p>
    <p><b>Tidal streams:</b> not shown. There's no reliable forecast of the stream along this open beach, so we show none rather than estimate it. The strong tidal currents here run through Masonboro Inlet and Mason Inlet, at each end of the island.</p>
    <p><b>Waves:</b> Copernicus global wave model (about 9 km), for the sea off the beach. Generated using E.U. Copernicus Marine Service Information.</p>
    <p><b>Wind, weather, UV, pressure and visibility:</b> Open-Meteo.com best-match weather models, mostly NOAA's (CC BY 4.0). <b>Water temperature</b>, and waves when the wave model can't be reached: Open-Meteo.</p>
    <p><b>Sun and moon times:</b> worked out on your phone, using formulas from SunCalc by Vladimir Agafonkin (BSD licence).</p>
    <p><b>Map:</b> coastline, beach and pier © OpenStreetMap contributors (ODbL), via Overture Maps.</p>
    <p><b>Accuracy:</b> NOAA's predictions are for calm weather: wind and air pressure can make the tide earlier or later, and higher or lower. The global wave model is coarse (about 9km), so waves at the beach can differ, especially close in. Wrightsville Beach is new in the beta and hasn't been checked against local knowledge yet.</p>
    <p id="infoUpdated"></p>` : BEACH.race ? `<p><b>Tide, tidal streams and waves:</b> Met Office North-West Shelf ocean and wave models (1.5 km), for the sea in Portland Race, about 1.8km south of the Bill. Generated using E.U. Copernicus Marine Service Information. The stream is the model's east-west current there; there is no local rule.</p>
    <p><b>Wind, weather, UV, pressure and visibility:</b> Met Office UKV (2 km) and global models, contains Met Office data licensed under CC BY-SA 4.0, via <a href="https://open-meteo.com/" rel="noopener">Open-Meteo.com</a> (CC BY 4.0). <b>Water temperature</b>, and waves when the Met Office wave model can't be reached: Open-Meteo.</p>
    <p><b>Sun and moon times:</b> worked out on your phone, using formulas from SunCalc by Vladimir Agafonkin (BSD licence).</p>
    <p><b>Map:</b> coastline, beaches and landmarks © OpenStreetMap contributors (ODbL), via Overture Maps.${FLOOD ? " Flood Tide places also contain OS data © Crown copyright and database right 2026." : ""}</p>
    <p><b>Accuracy:</b> the model's stream turns at the race agreed with published passage guides to within about 30 minutes (checked 19 to 21 Dec 2026), but its stream is much weaker than pilots report at strong springs, because its 1.5km grid smooths the race out. The race rating is a rule of thumb from the model, not a passage plan. Heights are above chart datum, set from the Admiralty Portland tide table (checked 20 Dec 2026): the model's high and low waters come about 30 minutes early, and its tide range is about 0.5m bigger than the table's, because the forecast point is out at the race, not in Portland Harbour. Portland Bill is new in the beta and hasn't been checked against local knowledge yet.</p>
    <p id="infoUpdated"></p>` : !BEACH.streams ? `<p><b>Sea level and waves:</b> Copernicus Mediterranean Sea physics and wave models (4.2 km), for the sea about 5km off Grifeu beach, Llançà. Generated using E.U. Copernicus Marine Service Information. There are no tidal streams worth showing here.</p>
    <p><b>Wind, weather, UV and pressure:</b> Open-Meteo.com best-match weather models (CC BY 4.0). <b>Visibility:</b> NOAA GFS via Open-Meteo, because the local model's visibility reads far too low on clear mornings here. <b>Water temperature</b>, and waves when the wave model can't be reached: Open-Meteo.</p>
    <p><b>Sun and moon times:</b> worked out on your phone, using formulas from SunCalc by Vladimir Agafonkin (BSD licence).</p>
    <p><b>Map:</b> coastline and beaches © OpenStreetMap contributors (ODbL), via Overture Maps.${FLOOD ? " Flood Tide places also contain OS data © Crown copyright and database right 2026." : ""}</p>
    <p><b>Accuracy:</b> the tide here is only about 10 to 20cm, so sea level is shown in centimetres above or below its average over the forecast, and it includes the effect of the weather. Waves are the largest you're likely to meet (the model's maximum wave height); close in at the beach they're often smaller. Water temperature is the day's lowest reading. Llançà is new in the beta and hasn't been checked against local knowledge yet.</p>
    <p id="infoUpdated"></p>` : `<p><b>Tide, tidal streams and waves:</b> Met Office North-West Shelf ocean and wave models (1.5 km), for the sea just off Deal beach. Generated using E.U. Copernicus Marine Service Information. Stream direction and turns follow the local rule for Deal (north from 2 hours before high water to 4 hours after, then south); strength comes from the model.</p>
    <p><b>Wind, weather, UV, pressure and visibility:</b> Met Office UKV (2 km) and global models, contains Met Office data licensed under CC BY-SA 4.0, via <a href="https://open-meteo.com/" rel="noopener">Open-Meteo.com</a> (CC BY 4.0). <b>Water temperature</b>, and waves when the Met Office wave model can't be reached: Open-Meteo.</p>
    <p><b>Sun and moon times:</b> worked out on your phone, using formulas from SunCalc by Vladimir Agafonkin (BSD licence).</p>
    <p><b>Map:</b> coastline and beaches © OpenStreetMap contributors (ODbL), via Overture Maps.${FLOOD ? " Flood Tide places also contain OS data © Crown copyright and database right 2026." : ""}</p>
    <p><b>Accuracy:</b> tide times are usually within about 15 minutes of the Deal tide table and heights within about 0.3m; the forecast includes the effect of the weather, which tide tables leave out. Heights are above chart datum, as in tide tables. Waves are the largest you're likely to meet (the Met Office's maximum wave height); close in at the beach they're often smaller than this. Water temperature is the day's lowest reading, because models run warm near the coast.</p>
    <p id="infoUpdated"></p>`],
  install: ["Add to Home Screen", `<p>Open this page in Safari on your iPhone, then:</p><ol><li>Tap the <b>Share</b> button (the square with an arrow).</li><li>Scroll down and tap <b>Add to Home Screen</b>.</li><li>Tap <b>Add</b>.</li></ol><p>Tidal Compass then opens full screen from its own icon.</p>`],
};
// ---------- Beta feedback: a quick note from the ☰ menu, and a 2-minute survey offered by a banner ----------
// Both post to one Google Form; its answers go to a Google Sheet. The ids come from the form's pre-filled link.
const FEEDBACK = { form: "1FAIpQLSerffoY57QpUoRokMoUpVAtwOt1QxKtvex5UkDHV2o06RC7BA", activities: "entry.1735601245", ease: "entry.635823511", safer: "entry.735013416",
  price: "entry.1734935761", improve: "entry.856286144", note: "entry.1606271427", details: "entry.2122561674", email: "entry.1236423541" };
// These must match the form's choices word for word, or Google drops the answer.
const SV_ACTS = ["Swimming", "Paddleboarding", "Kayaking", "Surfing", "Dinghy sailing", "Diving", "Boating", "Walking", "Fishing", "Other"];
const SV_SAFER = ["Yes", "No"], SV_PRICE = ["Free", "£3.99 a month", "£29.99 a year"];
const FB_TOPICS = ["Idea", "Something looks wrong", "Confusing", "I like this"];
const fbOn = () => !!(FEEDBACK.form && FEEDBACK.note);
const fbStore = (k, v) => { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch {} };
// What the tester was looking at, so a note can be matched to the forecast they saw. No personal data.
const fbDetails = topic => [topic, `${BEACH.place} · looking at ${fmt({ weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit", hourCycle: "h23" }).format(D ? viewAt() : Date.now())}`,
  `app v${document.querySelector('script[src^="app.js"]')?.src.split("v=")[1] || "?"}`,
  (/iPhone|iPad/.test(navigator.userAgent) ? "iPhone/iPad" : /Android/.test(navigator.userAgent) ? "Android" : "computer") + (matchMedia("(display-mode: standalone)").matches ? ", Home Screen" : "")].filter(Boolean).join(" · ");
async function fbPost(fields) {
  const body = new URLSearchParams();
  for (const [k, v] of Object.entries(fields)) if (FEEDBACK[k] && v != null && v !== "") [].concat(v).forEach(x => body.append(FEEDBACK[k], x));
  // Google Forms doesn't answer web pages directly, so its reply can't be read; a network failure still throws.
  await fetch(`https://docs.google.com/forms/d/e/${FEEDBACK.form}/formResponse`, { method: "POST", mode: "no-cors", body });
}
const chips = (name, opts, multi) => `<div class="fb-topics" role="group" aria-labelledby="${name}L" data-name="${name}"${multi ? " data-multi" : ""}>${opts.map(t => `<button type="button" aria-pressed="false">${esc(t)}</button>`).join("")}</div>`;
const wireChips = root => root.querySelectorAll(".fb-topics").forEach(g => { const bs = [...g.querySelectorAll("button")];
  bs.forEach(b => b.addEventListener("click", () => { const on = b.getAttribute("aria-pressed") !== "true"; if (!g.hasAttribute("data-multi")) bs.forEach(x => x.setAttribute("aria-pressed", "false")); b.setAttribute("aria-pressed", on); })); });
const picked = (root, name) => [...root.querySelectorAll(`[data-name="${name}"] [aria-pressed="true"]`)].map(b => b.textContent);
function fbSender(btn, msg, check, send) {
  btn.addEventListener("click", async () => {
    const err = check(); if (err) { msg.textContent = err; return; }
    if (!fbOn()) { msg.textContent = "Feedback isn't switched on yet in this test version. Sorry!"; return; }
    btn.disabled = true; msg.textContent = "Sending…";
    try { await send(); } catch { msg.textContent = "Couldn't send. Check your signal and try again."; btn.disabled = false; }
  });
}
function showFeedback() {
  $("sheetTitle").textContent = "Send feedback";
  $("sheetBody").innerHTML = `<p>What works, what's confusing, what's missing? Every note is read and helps shape Tidal Compass.</p>
    <span class="fb-label" id="topicL">Kind of note</span>${chips("topic", FB_TOPICS)}
    <label class="fb-label" for="fbNote">Your note</label>
    <textarea id="fbNote" rows="5" maxlength="2000" placeholder="e.g. The stream arrows were easy to read, but I wasn't sure what Lively means."></textarea>
    <label class="fb-label" for="fbEmail">Email, only if you'd like a reply (optional)</label>
    <input id="fbEmail" type="email" autocomplete="email" inputmode="email">
    <p class="when">We also send the beach and time you were looking at, the app version and your type of phone. Nothing else.</p>
    <p class="fb-msg" id="fbMsg" role="status"></p>
    <button type="button" class="primary" id="fbSend">Send</button>`;
  const root = $("sheetBody"); wireChips(root);
  fbSender($("fbSend"), $("fbMsg"), () => $("fbNote").value.trim() ? "" : ($("fbNote").focus(), "Please write a note first."), async () => {
    await fbPost({ note: $("fbNote").value.trim(), details: fbDetails(picked(root, "topic")[0]), email: $("fbEmail").value.trim() });
    root.innerHTML = `<p><b>Thank you!</b> Your note has been sent.</p>`; });
  $("sheet").hidden = false; $("fbNote").focus();
}
function showSurvey() {
  $("sheetTitle").textContent = "Help shape 3D Forecast";
  $("sheetBody").innerHTML = `<p>Five quick questions, about 2 minutes. Answer as many as you like.</p>
    <p class="fb-q" id="activitiesL"><b>1.</b> Select the activities you do</p>${chips("activities", SV_ACTS, true)}
    <p class="fb-q" id="easeL"><b>2.</b> How easy is the 3D Forecast to understand? <span class="when">1 = hard, 5 = very easy</span></p>${chips("ease", ["1", "2", "3", "4", "5"])}
    <p class="fb-q" id="saferL"><b>3.</b> Does it make you feel safer when planning an activity?</p>${chips("safer", SV_SAFER)}
    <p class="fb-q" id="priceL"><b>4.</b> The app will be free to use for seeing live conditions, but if you want to see future conditions it will be £3.99/month or £29.99/year. What option would you go for?</p>${chips("price", SV_PRICE)}
    <label class="fb-q" for="svImprove"><b>5.</b> Is there anything you can think of that might help us improve the app?</label>
    <textarea id="svImprove" rows="4" maxlength="2000"></textarea>
    <p class="when">We also send the beach you're looking at, the app version and your type of phone. Nothing else.</p>
    <p class="fb-msg" id="svMsg" role="status"></p>
    <button type="button" class="primary" id="svSend">Send answers</button>`;
  const root = $("sheetBody"); wireChips(root);
  const ans = () => ({ activities: picked(root, "activities"), ease: picked(root, "ease")[0], safer: picked(root, "safer")[0], price: picked(root, "price")[0], improve: $("svImprove").value.trim() });
  fbSender($("svSend"), $("svMsg"), () => Object.values(ans()).some(v => v && v.length) ? "" : "Please answer at least one question.", async () => {
    await fbPost({ ...ans(), details: fbDetails("Survey") }); fbStore("tc-survey", "done"); $("survey").hidden = true;
    root.innerHTML = `<p><b>Thank you!</b> Your answers help shape 3D Forecast.</p>`; });
  $("sheet").hidden = false;
}
// The survey banner: from a tester's 3rd visit (visits 30+ minutes apart), at most once a week, never again once answered.
(() => {
  const now = Date.now(), last = +fbStore("tc-last-open") || 0; let visits = +fbStore("tc-visits") || 0;
  if (now - last > 30 * 60000) fbStore("tc-visits", ++visits); fbStore("tc-last-open", now);
  const later = +fbStore("tc-survey-later") || 0, forced = new URLSearchParams(location.search).has("survey");
  if (forced || (fbOn() && fbStore("tc-survey") !== "done" && visits >= 3 && now - later > 7 * DAY)) $("survey").hidden = false;
  $("svYes").addEventListener("click", () => { $("survey").hidden = true; showSurvey(); });
  $("svLater").addEventListener("click", () => { $("survey").hidden = true; fbStore("tc-survey-later", now); });
})();
// About page on William (his idea, 21 Dec): LIVE for all since v=146 (William: "build it now"); ?about=0 hides (remembered per phone), ?about=1 returns. Copy in William's voice; he may edit it.
const ABOUT_PREVIEW = (() => { const q = new URLSearchParams(location.search).get("about"); try { if (q === "0") localStorage.setItem("tc-about", "0"); if (q === "1") localStorage.removeItem("tc-about"); return localStorage.getItem("tc-about") !== "0"; } catch { return q !== "0"; } })();
if (ABOUT_PREVIEW) { $("founderBtn").hidden = false; $("safetyBtn").textContent = "Safety"; }
const ABOUT_PAGE = `<img class="about-photo" src="img/william.jpg" width="640" height="800" alt="William Thomson on the beach below white chalk cliffs">
<h3>Why I built 3D Forecast</h3>
<p>To know what the sea is going to do, most of us open four or five apps: one for the tide, one for <b>tidal streams</b>, one for <b>wind</b>, one for <b>swell</b>. Then we have to work out in our heads how all those directions and strengths combine, what the conditions will actually be like, and what to look out for.</p>
<p><b>3D Forecast</b> does all of that for you. It brings the tide, tidal streams, wind and swell together in one 3D view of your beach, so you can see at a glance how they work together and what the sea will be doing.</p>
<h3>About me</h3>
<p>I'm William Thomson. I've spent my life in and on the sea as a watersports professional: swimmer, sailor, surfer, paddleboarder, wakeboarder and rescue diver.</p>
<p>I'm Head of <b>Tide School</b> and the author of the bestselling <b>The Book of Tides</b>. The Telegraph called me "The Prince of Tides".</p>`;
// Third-person About copy (William, 21 Dec).
const ABOUT_V2 = true;   // third-person copy LIVE since v=148 (William: "that's good"); ABOUT_PAGE (first person) kept for history
const ABOUT_PAGE2 = `<img class="about-photo" src="img/william.jpg" width="640" height="800" alt="William Thomson on the beach below white chalk cliffs">
<p>The <b>3D Beach Forecast</b> app was designed by <b>William Thomson FRGS</b>, dubbed "The Prince of Tides" by The Telegraph.</p>
<p>William is an experienced watersports professional: a swimmer, sailor, surfer, paddleboarder, wakeboarder and rescue diver. He is Head of <b>Tide School</b> and the author of the bestselling <b>The Book of Tides</b>.</p>
<h3>Why William built it</h3>
<p>William designed the app to make planning simpler and safer for people who love the beach.</p>
<p>Until now, to know what the sea was going to do, you had to open several apps: one for the tide, one for <b>tidal streams</b>, one for <b>wind</b>, one for <b>swell</b>. Then you had to work out in your head how all those directions and strengths combine, what the conditions would actually be like, and what to look out for.</p>
<p><b>3D Beach Forecast</b> does all of that for you. It brings the tide, tidal streams, wind and swell together in one 3D view of your beach, so you can see at a glance how they work together and what the sea will be doing.</p>
<h3>Help us improve it</h3>
<p>Tell us what works, what doesn't, and what you'd like to see next.</p>
<button type="button" class="learn-more" id="aboutFeedback">Send feedback</button>`;
// Slim menu (William, 21 Dec): About, Data & safety, Feedback only. LIVE since v=149 (William: "perfect"); ?menu=v1 shows the old menu (remembered per phone), ?menu=v2 returns.
// Install steps moved into the first-open notice (hidden once running from the Home Screen).
// Removed from the menu: Add to Home Screen, Learn to read the sea (lessons still open from "Learn more" in each scene pop-up).
const MENU2 = (() => { const q = new URLSearchParams(location.search).get("menu"); try { if (q === "v1") localStorage.setItem("tc-menu", "1"); if (q === "v2") localStorage.removeItem("tc-menu"); return localStorage.getItem("tc-menu") !== "1"; } catch { return q !== "v1"; } })();
if (MENU2) $("menu").querySelectorAll("[data-menu]").forEach(b => { b.hidden = !["founder", "datasafety", "fbhub"].includes(b.dataset.menu); });
function showDataSafety() {
  $("sheetTitle").textContent = "Data & safety";
  const disc = [...$("disclaimer").querySelectorAll(".sheet-card > p:not(.install-tip)")].map(p => p.outerHTML).join("");
  $("sheetBody").innerHTML = `<h3>Safety</h3>${disc}<h3>Data sources</h3>${INFO.data[1]}`;
  $("infoUpdated").textContent = $("updated").textContent;
  $("sheet").hidden = false; $("sheetClose").focus({ preventScroll: true }); for (let e = $("sheetBody"); e && e !== document.body; e = e.parentElement) e.scrollTop = 0;
}
function showFbHub() {
  $("sheetTitle").textContent = "Feedback";
  $("sheetBody").innerHTML = `<p>What works, what's confusing, what's missing? Every note is read and helps shape 3D Forecast.</p>
    <button type="button" class="learn-more" id="hubNote">Send a note</button>
    <button type="button" class="learn-more" id="hubSurvey">Take the 2-minute survey</button>`;
  $("hubNote").addEventListener("click", showFeedback); $("hubSurvey").addEventListener("click", showSurvey);
  $("sheet").hidden = false; $("sheetClose").focus();
}
const menuOpen = open => { $("menu").hidden = !open; $("menuBtn").setAttribute("aria-expanded", open); if (open) $("menu").querySelector("button").focus(); };
$("menuBtn").addEventListener("click", e => { e.stopPropagation(); menuOpen($("menu").hidden); });
document.addEventListener("click", e => { if (!$("menu").hidden && !e.target.closest("#menu")) menuOpen(false); });
$("menu").querySelectorAll("[data-menu]").forEach(b => b.addEventListener("click", () => { menuOpen(false); const k = b.dataset.menu;
  if (k === "about") return showDisc();
  if (k === "founder") { $("sheetTitle").textContent = "About"; $("sheetBody").innerHTML = ABOUT_V2 ? ABOUT_PAGE2 : ABOUT_PAGE; $("aboutFeedback")?.addEventListener("click", showFeedback); $("sheet").hidden = false; $("sheetClose").focus({ preventScroll: true }); for (let e = $("sheetBody"); e && e !== document.body; e = e.parentElement) e.scrollTop = 0; return; }
  if (k === "feedback") return showFeedback();
  if (k === "datasafety") return showDataSafety();
  if (k === "fbhub") return showFbHub();
  if (k === "survey") return showSurvey();
  if (k === "learn") { $("sheetTitle").textContent = "Learn to read the sea";
    $("sheetBody").innerHTML = `<div class="lessons">${[["streams", "Tidal streams", "Light blue arrows"], ["wind", "Wind", "Yellow badge"], ["swell", "Swell", "Navy badge"], ["tide", "Tide", "White box"]].map(([k2, t, d]) => `<button type="button" data-l="${k2}" class="l-${k2}"><b>${t}</b><span>${d}</span></button>`).join("")}</div>`;
    $("sheetBody").querySelectorAll("[data-l]").forEach(x => x.addEventListener("click", () => openLesson(x.dataset.l)));
    $("sheet").hidden = false; $("sheetClose").focus(); return; }
  $("sheetTitle").textContent = INFO[k][0]; $("sheetBody").innerHTML = INFO[k][1];
  if (k === "data") $("infoUpdated").textContent = $("updated").textContent;
  $("sheet").hidden = false; $("sheetClose").focus(); }));
addEventListener("keydown", e => { if (e.key === "Escape") { $("sheet").hidden = true; $("finder").hidden = true; $("picker").hidden = true; menuOpen(false); } });
new ResizeObserver(() => render()).observe($("scene"));
// Refresh when the app comes back to the front and the data is over 30 minutes old; redraw each minute.
document.addEventListener("visibilitychange", () => { if (!document.hidden && (!D || Date.now() - D.at > 30 * 60000)) refresh(); });
setInterval(() => { if (!document.hidden) render(); }, 60000);

let seen = null; try { seen = localStorage.getItem("tc-disclaimer"); } catch {}
// William (23 Dec 2026): every pop-up has an X at the top right, so you can always leave it quickly. It stays in reach
// (sticky) when a long pop-up is scrolled. On the first-open notice it does the same as "I understand".
{ const X_SVG = `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>`;
  const addX = (el, close) => { const b = document.createElement("button"); b.type = "button"; b.className = "x-close"; b.setAttribute("aria-label", "Close"); b.innerHTML = X_SVG;
    b.addEventListener("click", e => { e.stopPropagation(); close(); }); el.prepend(b); };
  document.querySelectorAll(".sheet > .sheet-card").forEach(card => { const sh = card.parentElement;
    addX(card, () => { if (sh.id === "disclaimer") $("discOk").click(); else if (sh.id === "finder") $("finderClose").click(); else if (sh.id === "sheet") $("sheetClose").click(); else sh.hidden = true; }); });
  addX($("survey"), () => $("svLater").click()); }
$("discSos").innerHTML = `In an emergency ${SOS}.`;
if (!seen) showDisc(); else floodStart();
D = restore();
if (D) { render(); if (Date.now() - D.at <= 30 * 60000) extend().then(render).catch(() => {}); }
if (!D || Date.now() - D.at > 30 * 60000) refresh();
}
