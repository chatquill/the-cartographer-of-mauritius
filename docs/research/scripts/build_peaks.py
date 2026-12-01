"""Build data/peaks.json from OSM peak nodes plus Wikipedia cross-checks."""
import json, sys

OSM_FILE, OUT = sys.argv[1], sys.argv[2]
osm = {e["id"]: e for e in json.load(open(OSM_FILE, encoding="utf-8"))["elements"]}

def node(i):
    return f"https://www.openstreetmap.org/node/{i}"

W_GEO = "https://en.wikipedia.org/wiki/Geography_of_Mauritius"
W_POUCE = "https://en.wikipedia.org/wiki/Le_Pouce"
W_PB = "https://en.wikipedia.org/wiki/Pieter_Both_(mountain)"
W_PPRN = "https://en.wikipedia.org/wiki/Piton_de_la_Petite_Rivi%C3%A8re_Noire"
W_MORNE = "https://en.wikipedia.org/wiki/Le_Morne_Brabant"
W_MORNE_FR = "https://fr.wikipedia.org/wiki/Morne_Brabant"
W_3M_FR = "https://fr.wikipedia.org/wiki/Trois_Mamelles"

MOKA, BLACK, WEST, SE, PLATEAU, EAST, NORTH = (
    "Moka–Port Louis", "Black River", "West (Rempart–Corps de Garde group)",
    "Grand Port–Savanne", "Central plateau hills", "East (Bambous)", "Northern plain hills")

# (osm node ids, name, alt names, range, region, gdd_height or None, extra sources [(m, url)], note)
P = [
 ([296150500], "Piton de la Petite Rivière Noire", ["Black River Peak"], BLACK, 9, "828 m", [(828, W_GEO), (828, W_PPRN)], "Highest point of Mauritius. A separate unnamed OSM summit 500 m to the north (node 380460891) is tagged 810 m."),
 ([1012761263], "Pieter Both", [], MOKA, 5, "820 m", [(820, W_GEO), (820, W_PB)], "Balanced boulder on the summit spire."),
 ([991418571], "Le Pouce", [], MOKA, 5, "812 m", [(812, W_POUCE), (820, W_GEO)], "Sources disagree: the Le Pouce article (book reference) and OSM give 812 m; the Geography of Mauritius list gives 820 m (citing peakery). 812 m kept."),
 ([1012181219], "Montagne Cocotte", ["Mont Cocotte", "Mount Cocotte"], BLACK, 10, "about 780 m", [(780, W_GEO)], "GDD puts it in the Black River range (south); range not confirmed by a source."),
 ([990209168], "Corps de Garde", [], WEST, 8, "about 720–740 m", [(720, W_GEO)], "Sources disagree: Wikipedia 720 m (prominence 382 m), OSM 740 m. Not settled."),
 ([1012216403], "Piton Savanne", [], SE, 12, None, [], "Not in the GDD. Highest summit of the Savanne range per OSM; height OSM only."),
 ([4421023721], "Junction Peak", [], MOKA, 5, None, [], "Not in the GDD."),
 ([9211962917], "Curepipe Point", [], PLATEAU, 7, None, [], "Not in the GDD. Name may be a modern survey name."),
 ([1891361747], "Guiby Peak", [], MOKA, 5, None, [], "Not in the GDD."),
 ([1890084044], "Calebasses Mountain", ["Montagne Calebasses"], MOKA, 5, None, [], "Not in the GDD."),
 ([4421111881, 1892228952], "Les Deux Mamelles", ["Deux Mamelles"], MOKA, 5, None, [], "Not in the GDD. Twin summits: OSM 642 m and 638 m."),
 ([2653541698], "Mount Lagrave", ["Montagne Lagrave"], SE, 12, None, [], "Not in the GDD."),
 ([1889826847], "Mount Bambou", ["Montagne Bambous", "Bambous Mountain"], EAST, 2, None, [], "GDD mentions the 'Bambous mountains' in region 2 but gives no height."),
 ([1889994823, 1891371018, 1891371021], "Trois Mamelles", ["Les Trois Mamelles"], WEST, 8, "check height", [(629, W_3M_FR)], "Three summits. French Wikipedia and OSM agree on 629 m for the highest. (hilltopviews shows 680 m from an older OSM edit; not independent.)"),
 ([4566516718], "Brise Fer", [], BLACK, 9, None, [], "Not in the GDD."),
 ([2780151097], "Snail Rock", [], MOKA, 5, None, [], "Not in the GDD."),
 ([4372991943], "Simonet Mountain", ["Mont Simonet"], WEST, 8, None, [], "Not in the GDD."),
 ([5327484343], "Piton Saint Denis", [], BLACK, 9, None, [], "Not in the GDD."),
 ([2750653653], "Piton du Fouge", [], BLACK, 10, None, [], "Not in the GDD. Southwest, near Le Morne/Baie du Cap."),
 ([1891371014], "Montagne du Rempart", ["Rempart Mountain", "Le Rempart"], WEST, 8, "check height", [], "OSM gives 600 m; no independent source found. GDD marks it 'check height'."),
 ([1891384065], "Piton du Milieu", [], PLATEAU, 7, None, [], "Not in the GDD."),
 ([9280769442], "Butte Chaumont", [], PLATEAU, 7, None, [], "Not in the GDD."),
 ([2750653651], "La Porte Mountain", ["Montagne La Porte"], BLACK, 10, None, [], "Not in the GDD."),
 ([1889906942], "Tourelle du Tamarin", ["Tourelle de Tamarin"], WEST, 8, "563 m", [(563, W_GEO)], ""),
 ([9280769457], "Mont Ébène", ["Mount Ebene"], PLATEAU, 7, None, [], "Not in the GDD."),
 ([828423453], "Le Morne Brabant", ["Le Morne", "Morne Brabant"], "Southwest peninsula", 10, "556 m", [(556, W_GEO), (556, W_MORNE), (555, W_MORNE_FR)], "French Wikipedia gives 555 m."),
 ([9280769533], "Mont d'Hauvillard", ["Mount D'Hauvillard"], PLATEAU, 7, None, [], "Not in the GDD."),
 ([4421248033], "Montagne Blanche", [], EAST, 2, None, [], "Not in the GDD. A second OSM node of the same name (485 m) lies 3 km east."),
 ([990152933], "Piton du Canot", [], BLACK, 10, None, [], "Not in the GDD."),
 ([1006773314], "Lion Mountain", ["Montagne du Lion"], SE, 1, "check height", [], "OSM gives 490 m; no independent source found. Above Vieux Grand Port."),
 ([1891384256], "Candos Hill", [], PLATEAU, 7, None, [], "Not in the GDD."),
 ([3750415308], "Le Chat et la Souris", [], EAST, 2, None, [], "Not in the GDD."),
 ([4397593665], "Mont Saint-Pierre", ["Mount Saint Pierre"], WEST, 8, None, [], "Not in the GDD."),
 ([10581036319], "Mont Nouvelle Découverte", [], MOKA, 6, None, [], "Not in the GDD."),
 ([2751467948], "Quoin Bluff", [], MOKA, 5, None, [], "Not in the GDD. English name; check for a French/Creole name."),
 ([10184552677], "Fayence Mountain", ["Montagne Fayence"], EAST, 2, None, [], "Not in the GDD."),
 ([9281206166], "Mont Camizard", [], SE, 1, None, [], "Not in the GDD. Near Lion Mountain."),
 ([1891469529], "Montagne des Créoles", [], SE, 1, None, [], "Not in the GDD. Above Rivière des Créoles, Grand Port."),
 ([9428288417], "Mont Vernon", ["Mount Vernon"], SE, 12, None, [], "Not in the GDD."),
 ([10184552701], "Mount Ravat", [], EAST, 2, None, [], "Not in the GDD."),
 ([2751467949], "Signal Mountain", ["Montagne des Signaux"], MOKA, 5, None, [], "Not in the GDD. Overlooks Port Louis."),
 ([9281206167], "Mont Piton Rouge", [], EAST, 2, None, [], "Not in the GDD."),
 ([6726581984, 10184552676], "Montagne Longue", ["Long Mountain"], MOKA, 5, None, [], "Not in the GDD. OSM has two nodes 2 km apart (one tagged 250 m); possibly a duplicate, check on the DEM."),
 ([9281206168], "Mont Brisé", ["Mont Fendu"], EAST, 2, None, [], "Not in the GDD."),
 ([9281206067], "Forbach Hill", ["Colline Forbach"], NORTH, 6, None, [], "Not in the GDD."),
 ([9297460643], "Butte aux Papayes", [], NORTH, 6, None, [], "Not in the GDD."),
 ([1891352478], "Nicolière Mountain", ["Montagne La Nicolière"], MOKA, 6, None, [], "Not in the GDD. No height in OSM."),
 ([1891361746], "Berthelot Peak", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([1891361751], "Mount Ory", ["Mont Ory"], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([1891384063], "Laselle Mountain", ["Mount La Selle"], PLATEAU, 7, None, [], "Not in the GDD. No height in OSM."),
 ([1893794468], "Crève Cœur", ["Creve Coeur"], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([1893794477], "Grand Peak", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([3859093211], "Priest's Peak", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([4319934766], "Morne Sec", [], BLACK, 9, None, [], "Not in the GDD. No height in OSM."),
 ([4421209485], "Cantin Peak", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([5763609354], "Mount William", [], NORTH, 6, None, [], "Not in the GDD. No height in OSM."),
 ([9211954216], "La Fenêtre", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([9211962920], "Virgins Peak", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([9225103732], "Mont Perruche", [], SE, 12, None, [], "Not in the GDD. No height in OSM."),
 ([10184552675], "Petit Morne", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
 ([1893794474], "Grand Glacis", [], MOKA, 5, None, [], "Not in the GDD. No height in OSM."),
]

def ele(e):
    v = e["tags"].get("ele")
    try:
        return float(v.split()[0].replace(",", ".")) if v else None
    except ValueError:
        return None

out = []
for ids, name, alts, rng, region, gdd_h, extra, note in P:
    main = osm[ids[0]]
    osm_heights = [(ele(osm[i]), node(i)) for i in ids if ele(osm[i]) is not None]
    by_source = [{"height_m": h, "source": u, "kind": "OpenStreetMap ele tag"} for h, u in osm_heights]
    by_source += [{"height_m": h, "source": u, "kind": "Wikipedia"} for h, u in extra]
    best = extra[0][0] if extra else (max(h for h, _ in osm_heights) if osm_heights else None)
    # verified: an independent (non-OSM) opened source agrees with the kept value,
    # and no opened source disagrees by more than 10 m.
    vals = [b["height_m"] for b in by_source]
    agree = bool(extra) and best is not None and all(abs(v - best) <= 10 for v in vals)
    out.append({
        "id": name.lower().replace(" ", "_").replace("'", "").replace("–", "-"),
        "name": name,
        "alt_names": alts,
        "height_m": int(best) if best is not None else None,
        "heights_by_source": by_source,
        "range": rng,
        "range_verified": name == "Le Pouce",
        "region": region,
        "lat": round(main["lat"], 5),
        "lon": round(main["lon"], 5),
        "coord_source": node(ids[0]),
        "in_gdd": gdd_h is not None,
        "gdd_height": gdd_h,
        "source_urls": [node(i) for i in ids] + [u for _, u in extra],
        "verified": agree,
        "notes": note,
    })

meta = {
    "description": "Named peaks of the main island of Mauritius.",
    "coordinates": "WGS84 decimal degrees from OpenStreetMap summit nodes (queried 2026-12-01 via Overpass API).",
    "verified_rule": "true only when a non-OpenStreetMap page that was opened gives the same height (within 10 m) and no opened source disagrees by more than 10 m. OSM-only heights are false. hilltopviews.org.uk and peakvisor.com copy OSM and are not counted as independent.",
    "range_rule": "Range is assigned by location using the GDD's grouping; only Le Pouce's range (Moka Range) is stated by a source.",
    "region": "GDD macro-region number (1-12) the peak sits in, assigned by location; a game decision, not a fact.",
    "license": "Coordinates and OSM heights: © OpenStreetMap contributors, ODbL.",
    "terrain_note": "The Copernicus DEM will give real summit heights; treat height_m as a label, not terrain truth.",
}
json.dump({"_meta": meta, "peaks": out}, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(len(out), "peaks;", sum(p["verified"] for p in out), "verified")
