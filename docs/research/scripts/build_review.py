"""Generate docs/REVIEW_PACK.md from the data files."""
import json, sys
root = sys.argv[1]
pk = json.load(open(f"{root}/data/peaks.json", encoding="utf-8"))["peaks"]
lm = json.load(open(f"{root}/data/landmarks.json", encoding="utf-8"))["landmarks"]
sp = json.load(open(f"{root}/data/species.json", encoding="utf-8"))["species"]

def esc(s):
    return str(s if s not in (None, "") else "—").replace("|", "/").replace("\n", " ")

def table(head, rows):
    out = ["| " + " | ".join(head + ["Correct? / Comment"]) + " |",
           "| " + " | ".join(["---"] * (len(head) + 1)) + " |"]
    for i, r in enumerate(rows, 1):
        out.append("| " + " | ".join([str(i)] + [esc(c) for c in r[1:]] + [" "]) + " |")
    return "\n".join(out)

def first_src(x):
    u = (x.get("source_urls") or [None])[0]
    return f"[link]({u})" if u else "none"

parts = []
parts.append("""# Review pack: *The Cartographer of Mauritius*

**For:** a Mauritian historian or naturalist who has not seen the project.
**What we ask:** read the one-page summary, then go through the tables and mark each line in the last column: ✓ if right, ✗ with a correction, or ? if unsure. Comments of any length are welcome. You do not need to check every line; the sections marked **Priority** matter most.

---

## 1. What the game is (one page)

*The Cartographer of Mauritius* is a small, non-commercial computer game made by a Mauritian for friends. You play a 17-year-old apprentice mapmaker on a Dutch ship in **September–October 1598**, when five ships under vice-admiral Wybrand van Warwijck stopped at the island and named it Mauritius. The island is uninhabited. You walk, climb and row around the whole island at real size (built from satellite elevation data), and draw the map as you go. The game ends when the map is complete.

There is no fighting and no danger beyond falling. Animals are tame because they have never met people: the player meets dodos, giant tortoises, parrots, fruit bats and many other species, and sketches them into a notebook. Plants and landscape follow the real island: dry forest in the west and north, wet forest and mist on the central plateau, mangroves at river mouths, a coral reef and lagoon around most of the coast, cliffs and surf in the south.

**What we want to get right:**

1. **The landscape of 1598.** Modern things are removed: no towns, roads, fields, sugar cane, deer, monkeys, casuarina trees or reservoirs. We need to know what the land looked like before people.
2. **Place names.** The game labels places with their modern names (an option shows Dutch-style names). We want the right spelling and the right place for each.
3. **Species.** Only animals and plants that were really on Mauritius in 1598, with correct names and today's conservation status (Extinct, Threatened, Surviving).
4. **History.** The few historical facts shown in the game.

**What is invented on purpose:** some extra caves inside real lava rock, three or four old shipwrecks, and a telescope (the first telescopes date from 1608; we keep it as a known liberty). Please tell us if any invention would feel wrong to a Mauritian player.

**How the facts were gathered:** from OpenStreetMap, Wikipedia (whose species pages cite the IUCN Red List), the Huygens Institute's VOC voyage database, the Atlas of Mutual Heritage and the Freshwater Ecoregions of the World site. Each fact in the project's data files carries its web link. Anything we could not confirm is marked as unverified. The full data files are `data/peaks.json`, `data/landmarks.json` and `data/species.json` in the project; this pack shows the parts that most need a local expert.

---
""")

# 2. Place names
names = [x for x in lm if x["kind"] in ("islet", "bay", "headland", "sea_cliff", "rocky_coast", "beach", "lagoon", "lagoon_bay", "cave", "waterfall", "crater", "crater_lake", "marsh")]
parts.append("## 2. Place names and spellings\n\nIs the spelling right? Is it the name a Mauritian would use? Is there a better older or Creole name? \"Alt. names\" are other names we found. Region numbers refer to the game's 12 map areas (1 = Grand Port in the southeast, then northward up the east coast and around the island).\n")
parts.append(table(["#", "Name", "Alt. names", "Kind", "Note"],
                   [[0, x["name"], ", ".join(x["alt_names"]), x["kind"].replace("_", " "), x["notes"]] for x in names]))

# 3. Peaks
parts.append("\n\n## 3. Peaks and heights (**Priority** for the starred ones)\n\nHeights are from OpenStreetMap and, where marked, Wikipedia. The terrain itself comes from satellite data, so these are labels, but they must not be wrong. \"Range\" is our grouping; please correct it.\n")
rows = []
for p in pk:
    star = "★ " if p["in_gdd"] or p["height_m"] and p["height_m"] >= 600 else ""
    srcs = "; ".join(f'{h["height_m"]:g} m ({"Wikipedia" if h["kind"] == "Wikipedia" else "OSM"})' for h in p["heights_by_source"]) or "no height found"
    rows.append([0, star + p["name"], ", ".join(p["alt_names"]), p["height_m"] and f'{p["height_m"]} m', srcs, p["range"]])
parts.append(table(["#", "Peak", "Alt. names", "Height used", "Heights by source", "Range"], rows))

# 4. 1598 landscape
parts.append("""

## 4. The landscape in 1598 (**Priority**)

These are assumptions the game builds on. Please say whether each is right, wrong or unknown.

""")
assum = [
 [0, "Forest covered the island from coast to summit; no open grassland except on the highest rocky ground and the Plaine Champagne heath.", "GDD"],
 [0, "Dry forest with ebony and palms in the north and west; wet forest with tree ferns and mist on the central plateau.", "GDD"],
 [0, "Mangroves lined the river mouths and Grand Port bay; Île d'Ambre had mangroves.", "GDD"],
 [0, "The coral reef and lagoon were roughly where they are today; gaps in the reef faced river mouths.", "GDD"],
 [0, "The south coast (Gris Gris, Souillac) had no reef and the surf hit the cliffs directly.", "GDD"],
 [0, "Beaches had no casuarina (filao) trees: these were introduced later.", "GDD"],
 [0, "Grand Bassin and Bassin Blanc were natural crater lakes in 1598.", "GDD, Wikipedia (Ganga Talao)"],
 [0, "Mare aux Vacoas was a wide upland marsh before the reservoir (today's dam). What was really there?", "GDD guess; no source found"],
 [0, "Mare aux Songes was a lake or marsh near the coast where dodos gathered.", "Wikipedia: 'once a lake, now a swamp'"],
 [0, "These are modern reservoirs and did not exist: Mare aux Vacoas, Mare Longue, Midlands, La Ferme, Tamarind Falls, Piton du Milieu, Bagatelle, Valetta, Eau Bleue reservoir, La Nicolière. Any others?", "OpenStreetMap"],
 [0, "Telfair's skink, Günther's gecko and the Round Island boa lived on the main island in 1598 as well as on the islets.", "GDD; Wikipedia supports it for Telfair's skink"],
 [0, "Plaine des Roches lava tubes held underground water reaching the shore.", "GDD, Int. J. Speleology paper"],
 [0, "The Le Morne 'underwater waterfall' is only an effect seen from the air, so the game leaves it out at ground level.", "our reading"],
]
parts.append(table(["#", "Assumption", "Basis"], assum))

# 5. Species
parts.append("\n\n## 5. Species and statuses (**Priority**)\n\n\"Status\" is what we plan to show: Extinct, Threatened (IUCN Critically Endangered, Endangered or Vulnerable) or Surviving. \"In 1598?\" is whether it lived on the main island then. Lines marked ⚑ are where we changed or doubt the original design. Lines marked + are species we propose adding.\n")
rows = []
for s in sp:
    mark = ("+ " if not s["in_gdd"] else "") + ("⚑ " if s["flags"] else "")
    p98 = {True: "yes", False: "no", None: "?"}[s["present_main_island_1598"]]
    rows.append([0, mark + s["common_name"], s["scientific_name"] or "species not named", s["status"] or "?", s["iucn_category"], s["extinction"], p98, "; ".join(s["flags"])])
parts.append(table(["#", "Name", "Scientific name", "Status", "IUCN (as found)", "Extinct", "In 1598?", "Our doubt"], rows))

# 6. History
parts.append("""

## 6. History claims

| # | Claim shown in the game | Source | Correct? / Comment |
| --- | --- | --- | --- |
| 1 | Eight Dutch ships left Texel on 1 May 1598 under Jacob van Neck; a storm split them in August | Huygens VOC database | |
| 2 | Five ships under vice-admiral Wybrand van Warwijck reached the island: *Amsterdam*, *Vriesland*, *Gelderland*, *Utrecht*, *Zeelandia* | Huygens VOC database | |
| 3 | Van Warwijck sailed on the *Amsterdam* | Huygens VOC database | |
| 4 | They sighted the island on 17 September 1598 and anchored in the southeast bay between 18 and 20 September (sources differ) | Wikipedia (EN, NL), Huygens | |
| 5 | They named the bay *Port de Warwick* / *Warwijck's Haven* (now Grand Port) | Wikipedia, Atlas of Mutual Heritage | |
| 6 | They named the island after Maurice of Nassau, stadtholder of the Dutch Republic | Wikipedia | |
| 7 | They left on 2 October 1598 for Bantam | Wikipedia, Huygens | |
| 8 | Helmsman Heyndrick Jolinck of the *Vriesland* drew the harbour | Atlas of Mutual Heritage | |
| 9 | Portuguese ships had seen the island from 1507 (they called it *Cirne*); nobody had settled | Wikipedia | |
| 10 | The island appears as *Dina Arobi* on the Cantino map of about 1502, an Arabic-derived name | Wikipedia | |
| 11 | The Dutch settled in 1638 and left in 1710 | Wikipedia | |
| 12 | The last widely accepted dodo sighting was in 1662 | Wikipedia | |
| 13 | Telescopes did not exist yet in 1598 (first known in the Netherlands in 1608); the game's spyglass is a deliberate liberty | Wikipedia | |
| 14 | Did the 1598 sailors give the island the name *Prins Maurits van Nassaueiland*? Did they also name it after a ship? | Wikipedia (doubtful) | |
""")

# 7. Open items
parts.append("""
## 7. Open items we could not verify

| # | Question | Correct? / Comment |
| --- | --- | --- |
| 1 | Heights of Lion Mountain (490 m?), Montagne du Rempart (600 m?) and Corps de Garde (720 or 740 m?) | |
| 2 | Le Pouce: 812 m or 820 m? | |
| 3 | Where exactly is Cascade 500 Pieds, and how high is it? Where are the Exil, Léon and Cécile falls? | |
| 4 | Heights of Alexandra Falls, Eau Bleue and the tallest Tamarind Fall | |
| 5 | Lengths of Black River, Rivière Tamarin, Rivière des Galets, Rivière Savanne, Rivière du Rempart, Rivière du Poste de Flacq, Rivière des Lataniers | |
| 6 | Is *Pandanus utilis* (vacoas) native to Mauritius or brought from Madagascar? | |
| 7 | Which native giant millipede, stick insect, beetles, land snails, mullets, freshwater shrimp, bois clou, café marron and orchids should the game show? Please name species | |
| 8 | Were dugongs in the lagoon in 1598? | |
| 9 | Did seabirds (boobies, petrels, terns) breed on the northern islets in 1598? | |
| 10 | Which plant is "makak", and which is "bois de fer" (ironwood)? | |
| 11 | What was at Mare aux Vacoas before the dam? | |
| 12 | Before 1598, was the island called *Cirne* or *Diego Rodriguez*? | |
| 13 | Are there real caves worth adding (Caverne de Vacoas, Trois Cavernes, La Cave Madame)? | |
| 14 | Anything a Mauritian player would find wrong or disrespectful that we have not asked about | |

---

## 8. Sending feedback

Thank you for your time. Please send your marked-up copy, or just a list of line numbers with comments, to:

**Contact:** _[owner to fill in: name and email]_

A scan, photo or reply email is fine. If you would like to be credited in the game, tell us the name to use.
""")
open(f"{root}/docs/REVIEW_PACK.md", "w", encoding="utf-8").write("\n".join(parts))
print("ok", len(names), len(pk), len(sp))
