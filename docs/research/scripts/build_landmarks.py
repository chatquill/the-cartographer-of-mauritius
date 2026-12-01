"""Build data/landmarks.json. Coordinates from OSM Overpass dumps; facts from opened pages."""
import json, sys, glob, os

osm_dir, OUT = sys.argv[1], sys.argv[2]
OSM = {}
for f in glob.glob(os.path.join(osm_dir, "*.json")):
    try:
        for e in json.load(open(f, encoding="utf-8"))["elements"]:
            OSM[(e["type"][0], e["id"])] = e
    except (ValueError, KeyError):
        pass

def osm(ref):
    """ref like 'n1234' or 'w567' or 'r89'."""
    if not ref:
        return None, None, None
    t, i = ref[0], int(ref[1:])
    e = OSM.get((t, i))
    if e is None:
        raise SystemExit(f"missing OSM element {ref}")
    c = e.get("center", e)
    kind = {"n": "node", "w": "way", "r": "relation"}[t]
    return round(c["lat"], 5), round(c["lon"], 5), f"https://www.openstreetmap.org/{kind}/{i}"

FEOW = "https://www.feow.org/ecoregions/details/586"
WLR = "https://en.wikipedia.org/wiki/List_of_rivers_of_Mauritius"
W_TAC = "https://en.wikipedia.org/wiki/Trou_aux_Cerfs"
W_GT = "https://en.wikipedia.org/wiki/Ganga_Talao"
W_CHAM = "https://en.wikipedia.org/wiki/Chamarel"
W_ROCH = "https://en.wikipedia.org/wiki/Rochester_Falls"
W_TAM = "https://en.wikipedia.org/wiki/Tamarind_Falls"
W_MAS = "https://en.wikipedia.org/wiki/Mare_aux_Songes"
W_MAV = "https://en.wikipedia.org/wiki/Mare_aux_Vacoas"
W_BRG = "https://en.wikipedia.org/wiki/Black_River_Gorges_National_Park"
W_GEO = "https://en.wikipedia.org/wiki/Geography_of_Mauritius"
W_GRSE = "https://en.wikipedia.org/wiki/Grand_River,_Mauritius"
W_TELF = "https://en.wikipedia.org/wiki/Leiolopisma_telfairii"
IJS = "https://digitalcommons.usf.edu/ijs/vol27/iss1/9/"
BIRDLIFE_PBD = "https://datazone.birdlife.org/site/factsheet/pont-bon-dieu-iba-mauritius/text"
MA_CAVES = "https://mauritiusattractions.com/lava-tube-caves-mauritius-i-454.html"

R, I, NG = "real", "invented", "not in GDD"
L = []

def add(name, kind, region, ref=None, alt=None, gdd=R, natural=True, facts=None, src=None, verified=False, notes=""):
    lat, lon, url = osm(ref)
    srcs = ([url] if url else []) + (src or [])
    L.append({
        "id": name.lower().replace(" ", "_").replace("'", "").replace("’", ""),
        "name": name, "alt_names": alt or [], "kind": kind, "region": region,
        "lat": lat, "lon": lon, "coord_source": url,
        "facts": facts or {}, "natural_in_1598": natural, "gdd_status": gdd,
        "source_urls": srcs, "verified": verified, "notes": notes,
    })

# ---- Rivers (lengths only where a page states them) ----
add("Grand River South East", "river", 2, alt=["Grande Rivière Sud-Est", "GRSE"], facts={"length_km": 34}, src=[FEOW, W_GRSE], verified=True, notes="Longest river of Mauritius (FEOW).")
add("Rivière du Poste", "river", 12, facts={"length_km": 23}, src=[FEOW], verified=True)
add("Grand River North West", "river", 5, alt=["Grande Rivière Nord-Ouest"], facts={"length_km": 22}, src=[FEOW], verified=True)
add("Rivière La Chaux", "river", 12, facts={"length_km": 22}, src=[FEOW], verified=True)
add("Rivière des Créoles", "river", 1, facts={"length_km": 20}, src=[FEOW], verified=True)
for n, reg, alt in [("Black River", 9, ["Grande Rivière Noire"]), ("Rivière Tamarin", 8, ["Tamarin River"]),
                    ("Rivière des Galets", 11, []), ("Rivière Savanne", 11, ["Savanne River"]),
                    ("Rivière du Rempart", 6, []), ("Rivière du Poste de Flacq", 2, []),
                    ("Rivière des Lataniers", 5, [])]:
    add(n, "river", reg, alt=alt, facts={"length_km": None}, src=[WLR], notes="Named in the GDD river list. No length found on an opened page.")
add("Rivière du Tombeau", "river", 5, gdd=NG, facts={"length_km": None}, src=[WLR], notes="Not in the GDD. Flows into Baie du Tombeau north of Port Louis.")
add("Rivière Citrons", "river", 5, gdd=NG, alt=["Rivière Citron"], facts={"length_km": None}, src=[WLR], notes="Not in the GDD.")

# ---- Waterfalls ----
add("Chamarel Falls", "waterfall", 10, "n248643391", alt=["Chamarel Waterfalls"], facts={"height_m": 95, "height_alt_m": 100, "river": "Rivière du Cap"}, src=[W_CHAM], verified=True, notes="Wikipedia gives 95 m and also mentions 100 m. GDD 'about 83–100 m, highest on the island': the 'highest' claim is not confirmed by an opened page.")
add("Tamarind Falls", "waterfall", 8, "n4601459069", alt=["Seven Cascades", "Sept Cascades", "Tamarin Falls"], facts={"tiers": 7, "river": "Rivière Tamarin", "height_m": None}, src=[W_TAM], verified=True, notes="Wikipedia: a series of seven cataracts on the Rivière Tamarin. OSM maps several more unnamed falls along the same gorge. No height on an opened page (GDD 'tallest about 45 m' unverified). The Tamarind Falls reservoir lies just upstream and is modern.")
add("Alexandra Falls", "waterfall", 9, "n828423207", facts={"height_m": None}, src=[], notes="Position from OSM; GDD 'about 700 m up' not checked against a page.")
add("Rochester Falls", "waterfall", 11, "n1890598240", facts={"height_m": 10, "foot_elevation_m": 152, "river": "Rivière Savanne"}, src=[W_ROCH], verified=True, notes="About 10 m high on the Savanne River, 2.5 km from Souillac (Wikipedia). GDD 'widest fall' not confirmed by an opened page.")
add("Eau Bleue", "waterfall", 12, "n12124401641", facts={"height_m": None}, src=[], notes="OSM waterfall node. A modern 'Eau Bleue Reservoir' sits just upstream (OSM way 269888814): the pool may be natural, the lake above is not.")
add("Cascade 500 Pieds", "waterfall", 9, alt=["500 Feet Waterfall"], facts={"height_m": None}, src=[], notes="Not found as a named OSM feature and no opened page gives its position or height. Needs a reviewer.")
add("Grand River South East falls", "waterfall", 2, "n248139452", facts={"height_m": None}, src=[W_GRSE], notes="OSM has an unnamed waterfall near the GRSE mouth at this point; that it is 'the' GRSE falls is an assumption.")
add("Exil, Léon and Cécile falls", "waterfall", 8, facts={"height_m": None}, src=[], notes="Names from GDD (part of the Tamarind Falls / Seven Cascades trail). Not found in OSM or on an opened page.")
for ref, n, reg in [("n3808765595", "Cascade des Galets", 9), ("n10241434814", "Cascade Mare aux Joncs", 9),
                    ("n4421004670", "Cascade Tortue", 12), ("n5737380656", "Cascade Mamzelle", 11),
                    ("n246622701", "Minissy Waterfall", 5), ("n12357443001", "Citron Waterfall", 5)]:
    add(n, "waterfall", reg, ref, gdd=NG, src=[], notes="Not in the GDD. Named waterfall in OSM; no height found.")

# ---- Lakes, craters, marshes ----
add("Grand Bassin", "crater_lake", 7, "r1789151", alt=["Ganga Talao"], facts={"altitude_m": 550}, src=[W_GT], verified=True, notes="Wikipedia: lake in a volcanic crater, about 550 m altitude. Natural lake (GDD). The Hindu shrine is modern and must not appear.")
add("Bassin Blanc", "crater_lake", 12, "n4360748167", src=[], notes="OSM tags it as a volcano crater. Natural crater lake per GDD (FEOW); FEOW page not re-opened for this record.")
add("Trou aux Cerfs", "crater", 7, "n1891384067", alt=["Trou-aux-Cerfs", "Murr's Crater"], facts={"summit_m": 605, "diameter_m": "300–350", "depth_m": 80}, src=[W_TAC], verified=True, notes="Wikipedia: 605 m high, 300–350 m across, about 80 m deep. OSM node tagged 525 m (probably the crater floor). A small lake on the floor is not confirmed here.")
add("Trou Kanaka", "crater", 7, "n1012181018", facts={"altitude_m_osm": 570}, src=[], notes="OSM volcano node, 570 m. No other page opened.")
add("Mare aux Songes", "marsh", 1, alt=[], src=[W_MAS], notes="Wikipedia: once a lake, now a swamp; main dodo fossil site. Exact outline not in OSM query results; coordinates left blank.")
add("Mare aux Vacoas", "marsh", 7, "w22882588", natural=None, facts={"modern_reservoir_built": 1885}, src=[W_MAV], notes="Today the island's largest reservoir (Wikipedia gives 1885 but cites no sources). What was there in 1598 (marsh, pond or valley) is not stated by any opened page; GDD's 'wide upland marsh' is a design choice.")
add("Plaine Champagne", "plateau", 9, gdd=R, src=[], notes="GDD mentions it above 500 Pieds. Upland heath plateau; coordinates not looked up.")
add("Seven Coloured Earths", "geological", 10, alt=["Terres des Sept Couleurs", "Chamarel coloured earths"], src=[W_CHAM], verified=True, notes="Wikipedia Chamarel page names it as a natural attraction near the village.")
add("Macchabée forest", "forest", 9, alt=["Macchabé"], src=[W_BRG], notes="Upland forest in Black River Gorges National Park (67.54 km², proclaimed 1994).")

# ---- Modern reservoirs: must NOT exist in 1598 ----
for ref, n, reg in [("w461155021", "Mare Longue Reservoir", 7), ("w422499557", "Midlands Dam reservoir", 7),
                    ("w158605915", "La Ferme Reservoir", 8), ("r7419541", "Tamarind Falls Reservoir", 8),
                    ("w422876973", "Piton du Milieu reservoir", 7), ("w507755283", "Bagatelle Dam", 5),
                    ("w22894669", "Valetta Lake", 7), ("w269888814", "Eau Bleue Reservoir", 12)]:
    gs = "real (GDD: remove for 1598)" if n.split()[0] in ("Mare", "Midlands", "La", "Tamarind") else NG
    add(n, "reservoir", reg, ref, gdd=gs, natural=False, src=[],
        notes="OSM tags this water body as a reservoir/dam. Remove from the 1598 terrain." + ("" if gs != NG else " Not listed in the GDD's reservoir list."))
add("La Nicolière Reservoir", "reservoir", 6, gdd=NG, natural=False, src=[], notes="Known reservoir in the north; not returned by the OSM name query. Find it on the DEM/OSM before terrain work. Not in the GDD.")

# ---- Caves ----
add("Plaine des Roches lava tubes", "cave", 3, gdd="real, expanded", src=[IJS, MA_CAVES], notes="GDD: largest system, underground water reaching the shore (IJS paper). Paper not re-opened for this record.")
add("Roches Noires tubes (Princess Margaret Cave)", "cave", 3, "n11736582461", alt=["Princess Margaret Cave"], gdd=R, src=[], notes="OSM maps seven entrances of 'Princess Margaret Cave' near Roches Noires. Matching it to the GDD's 'Roches Noires tubes' is an assumption. The name is modern (colonial era).")
add("La Cave Madame", "cave", 3, "n4999559478", gdd=NG, src=[], notes="Not in the GDD. OSM cave entrance, northeast.")
add("Pont Bon Dieu tubes", "cave", 6, "n991417597", gdd=R, src=[BIRDLIFE_PBD], notes="OSM cave entrance 'Pont Bon Dieu'.")
add("Caverne de Vacoas", "cave", 7, "n11259674037", gdd=NG, src=[], notes="Real lava tube in OSM on the central plateau; could replace the GDD's invented 'Plateau tube'.")
add("Trois Cavernes", "cave", 8, "n2914991515", gdd=NG, src=[], notes="Not in the GDD. OSM cave entrance in the west.")
add("Plateau tube", "cave", 7, gdd="real area, invented cave", src=[MA_CAVES], notes="Invented by the GDD.")
add("Surinam tube", "cave", 12, gdd="real area, invented cave", src=[MA_CAVES], notes="Invented by the GDD.")
for n, reg in [("Gorge grotto", 9), ("Le Morne sea cave", 10), ("Gris Gris sea cave", 11), ("Lion Mountain cave", 1)]:
    add(n, "cave", reg, gdd=I, natural=True, src=[], notes="Invented by the GDD.")

# ---- Islets ----
ISL = [
 ("w13453590", "Île aux Aigrettes", 1, R, [], "Coral islet with dry forest."),
 ("w13453578", "Île de la Passe", 1, R, [], ""),
 ("w13453496", "Île aux Fouquets", 1, R, ["Île au Phare"], "The GDD's 'Île aux Phares' appears to be this lighthouse islet; OSM name is Île aux Fouquets. The lighthouse is modern."),
 ("w13453536", "Îlot Vacoas", 1, NG, [], "Not in the GDD. Grand Port islet; Bojer's skink occurs here (Wikipedia)."),
 ("w13453931", "Île aux Fous", 1, NG, [], "Not in the GDD."),
 ("w13453953", "Île Marianne", 1, NG, [], "Not in the GDD."),
 ("w663152828", "Rocher des Oiseaux", 1, NG, [], "Not in the GDD."),
 ("w13453940", "Îlot des Deux Cocos", 1, NG, [], "Not in the GDD. Blue Bay."),
 ("w404517750", "Île au Chat", 1, NG, [], "Not in the GDD. Mahébourg bay."),
 ("w404517749", "Île au Singe", 1, NG, [], "Not in the GDD. Mahébourg bay; 'singe' (monkey) refers to an introduced animal, so the name itself is post-1598."),
 ("r5337913", "Île aux Cerfs", 2, R, [], "'Cerfs' (deer) were introduced after 1598; fine as a modern name only."),
 (None, "Île de l'Est", 2, R, [], "Not returned by the OSM query; coordinates not checked."),
 ("w358481121", "Île aux Oiseaux", 2, NG, [], "Not in the GDD."),
 ("r13234568", "Île d'Ambre", 3, R, [], ""),
 ("w13453568", "Coin de Mire", 4, R, ["Gunner's Quoin"], ""),
 ("w267488957", "Flat Island", 4, R, ["Île Plate"], ""),
 ("w267488959", "Gabriel Island", 4, R, ["Îlot Gabriel"], ""),
 ("w267488960", "Pigeon Rock", 4, NG, ["Pigeon's Rock"], "Not in the GDD."),
 ("w13453748", "Round Island", 4, R, ["Île Ronde"], "Telfair's skink endemic here today; was once numerous on Mauritius and Flat Island (Wikipedia)."),
 ("w267826936", "Serpent Island", 4, R, ["Île aux Serpents"], ""),
 ("w13453925", "Île aux Bénitiers", 10, R, [], ""),
 ("w13453753", "Îlot Fourneau", 10, NG, [], "Not in the GDD. Le Morne lagoon."),
 ("w611244269", "Malay Island", 8, NG, [], "Not in the GDD. Black River lagoon; English modern name."),
 ("w23006891", "Îlot Fortier", 8, NG, [], "Not in the GDD. Black River lagoon."),
 ("n828423325", "Îlot aux Sancho", 11, NG, [], "Not in the GDD. South coast."),
]
for ref, n, reg, gs, alt, note in ISL:
    src = [W_GEO] if n in ("Île aux Aigrettes", "Île de la Passe", "Coin de Mire", "Île d'Ambre", "Flat Island", "Gabriel Island", "Round Island", "Serpent Island", "Île de l'Est", "Île aux Cerfs") else []
    if n == "Round Island":
        src.append(W_TELF)
    add(n, "islet", reg, ref, alt=alt, gdd=gs, src=src, verified=bool(ref) and bool(src), notes=note)

# ---- Coastal features ----
COAST = [
 ("n828422939", "Blue Bay", 1, R, "bay", ""),
 ("n5980698962", "Pointe du Diable", 2, NG, "headland", "Not in the GDD. OSM alt names: Pointe Canon."),
 ("n9281206170", "Anse Bambou", 2, NG, "bay", "Not in the GDD."),
 ("n124186775", "Pointe des Lascars", 3, NG, "headland", "Not in the GDD."),
 ("w351208823", "Paquet Bay", 3, NG, "lagoon_bay", "Not in the GDD."),
 ("n11056841080", "Roche Qui Pleure", 11, NG, "sea_cliff", "Not in the GDD. Basalt cliff near Gris Gris where waves 'weep' down the rock."),
 ("n12400046276", "Le Morne 'underwater waterfall'", 10, NG, "seabed_illusion", "Not in the GDD. An optical effect of sand moving down the reef slope, seen only from the air. Not visible from the ground or a boat."),
]
for ref, n, reg, gs, k, note in COAST:
    add(n, k, reg, ref, gdd=gs, src=[], notes=note)
for n, reg, k in [("Gris Gris", 11, "sea_cliff"), ("Souillac coast", 11, "sea_cliff"), ("Pointe aux Caves", 8, "rocky_coast"),
                  ("Cap Malheureux", 4, "headland"), ("Port Louis natural harbour", 5, "bay"), ("Baie du Tombeau", 5, "bay"),
                  ("Tamarin Bay", 8, "bay"), ("Grand Baie", 4, "bay"), ("Grand Port bay", 1, "bay"), ("Le Morne lagoon", 10, "lagoon"),
                  ("Poudre d'Or coast", 3, "rocky_coast"), ("Belle Mare beach", 2, "beach"), ("Flic en Flac beach", 8, "beach"),
                  ("Baie du Cap", 10, "bay")]:
    add(n, k, reg, gdd=R, src=[], notes="Named in the GDD coastline table. Coordinates not looked up; take from OSM in the terrain pipeline.")

meta = {
    "description": "Rivers, waterfalls, lakes, craters, marshes, caves, islets and coastal features of Mauritius for the 1598 game world.",
    "fields": {
        "kind": "river | waterfall | crater_lake | crater | marsh | plateau | geological | forest | reservoir | cave | islet | bay | headland | sea_cliff | rocky_coast | beach | lagoon | lagoon_bay | seabed_illusion",
        "region": "GDD macro-region 1-12 (game assignment by location).",
        "natural_in_1598": "true = existed in natural form; false = modern (reservoirs); null = unknown.",
        "gdd_status": "real | invented | real, expanded | real area, invented cave | not in GDD",
        "facts": "Numbers stated by a source in source_urls; null where no opened page gave one.",
    },
    "verified_rule": "true only when an opened page (other than OSM for positions) confirms the record's name and every non-null number in facts. Position-only OSM records are false.",
    "coordinates": "WGS84 centre points from OpenStreetMap (Overpass API, 2026-12-01); null where not looked up.",
    "license": "Coordinates © OpenStreetMap contributors, ODbL.",
}
json.dump({"_meta": meta, "landmarks": L}, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(len(L), "landmarks;", sum(x["verified"] for x in L), "verified")
