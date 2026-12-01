# The Cartographer of Mauritius — Game Design Document

## Overview

An adventurous, no-combat exploration game. You map the whole real island of Mauritius at 1:1 scale, as it was when the Dutch landed in 1598. The game ends when your map is complete.

**Title:** *The Cartographer of Mauritius*.

**Engine:** Godot 4 with the Terrain3D plugin.

**Player fantasy:** you are the young cartographer of a Dutch fleet. You are the first person to walk this island's forests, climb its peaks and see its waterfalls, and you put all of it on paper.

### Design pillars

1. **Real island, real shape.** The coastline, mountains, rivers, waterfalls, crater lakes, gorges, reef and islets match real Mauritius. Invented content is limited to extra caverns inside the real volcanic rock.
2. **Untouched wilderness.** The only human-made things are the ships, one small beach camp and a few old wrecks. There are no towns, roads, plantations or ruins.
3. **Nothing too hard.** There is no combat, no hunger and no time limit, and animals never hurt you. Only falls and running out of breath underwater cost health, and at zero you simply wake at the nearest camp with all progress kept.
4. **Exploring is the reward.** Every new view fills in part of the map. Every new creature fills a sketchbook page. Every new tool opens a new kind of place.

### Win condition

The map has a fixed set of **regions** (about 40) and **landmarks** (about 120). Once every region is surveyed and every main landmark is sketched, the captain calls the crew back to the ship. The ending shows your finished hand-drawn map, with your sketchbook as an epilogue. Creatures and secrets are optional extras for players who want 100%.

### Target experience

- Session length: 20–60 minutes.
- Full completion: about 8–15 hours. The main map alone takes about 5–8.
- Audience: fans of cozy exploration games such as *A Short Hike*, *Firewatch*, *Alba: A Wildlife Adventure* and *Outer Wilds* (minus its time pressure).

## Historical and natural setting

The game takes place in September–October 1598, during the first Dutch stay on Mauritius. Five ships under vice-admiral Wybrand van Warwijck sighted the island on 17 September and anchored on 20 September in the bay they named Port de Warwick, now Grand Port ([Wikipedia](https://en.wikipedia.org/wiki/History_of_Mauritius)). They named the island after Prince Maurice of Nassau and stayed until early October to take on food and water ([Huygens VOC database](https://resources.huygens.knaw.nl/das/detailVoyage/91064)).

### How the game uses history

- **The player:** a fictional young cartographer's apprentice on the ship *Amsterdam*, van Warwijck's flagship ([Huygens](https://resources.huygens.knaw.nl/das/detailVoyage/91064)). Real people appear only in the background, such as the captain giving orders.
- **The time limit is soft.** The fleet must leave "when the map is done". There is no real-time countdown.
- **Names on the map:** the player names places as they find them. Each landmark offers the real modern name as the default, for example *Le Morne*, *Pieter Both*, *Black River Gorges*. An optional setting switches to Dutch-style names of the time, such as *Warwijck Haven* for Grand Port.
- **Soft history lesson:** the end credits add one page on what happened next. The Dutch settled in 1638 and later left. The dodo was gone within about 70 years, and much of the lowland forest was cut. The tone is gentle, not preachy.

### What the island was like

- **Almost no humans had ever lived there.** Arab and Portuguese sailors had passed by, but nobody settled. Animals have no fear of people, which shapes how creatures behave in the game: they walk right up to you.
- **Forest from coast to summit.** Dry lowland forest with ebony and palms covers the north and west. Wet upland rainforest with tree ferns, mosses and mist covers the central plateau. Mangroves line the river mouths and the bays.
- **The lagoon.** A coral reef rings most of the island and keeps the lagoon calm and turquoise. Breaks in the reef sit opposite the river mouths, and the south coast has stretches with no reef, where big waves hit cliffs.
- **Weather.** September–October is the dry, mild end of winter. Trade winds blow from the southeast. The east and the uplands get passing showers, and the west is sunny and dry.

### Human-made things allowed in the game

| Object | Where | Purpose |
| --- | --- | --- |
| The five ships at anchor | Grand Port bay | Start and end point, visible from many peaks |
| Beach camp: tents, a fire, barrels, a longboat | Shore of Grand Port bay | Hub, save point, tool upgrades |
| Old Portuguese/Arab shipwrecks (3–4) | Reefs and beaches | Tool finds and story notes |
| Survey cairns built by the player | Peaks and viewpoints | Fast-travel and map progress markers |

Nothing else: no buildings, roads, fields, ruins or towns.

## The island

The whole island is built from real elevation data at 1:1 scale: about 65 km north–south, 45 km east–west and 2,011 km² ([Wikipedia](https://en.wikipedia.org/wiki/Geography_of_Mauritius)). That fits inside Terrain3D's 65.5 × 65.5 km maximum. Every mountain, valley, river and coastline comes from the data. Hand edits only remove modern human changes and add extra caves.

### Undoing the modern landscape

These present-day features must be removed or changed back to their 1598 state:

- **Reservoirs become natural valleys or marshes.** Mare aux Vacoas, Mare Longue, Midlands, La Ferme and Tamarind Falls reservoir are all dams. Sculpt their valleys back and make Mare aux Vacoas a wide upland marsh.
- **Flatten modern cuttings.** Remove road cuts, quarries, the airport platform at Plaine Magnien and the port's land reclamation at Port Louis.
- **Keep natural lakes.** Grand Bassin and Bassin Blanc are the island's natural crater lakes ([FEOW](https://www.feow.org/ecoregions/details/586)).
- **Coast:** restore mangroves and marsh at the river mouths, and keep the reef line where the modern reef is.

### Mountains

Mauritius has three main ranges: Black River in the southwest, Moka–Port Louis in the northwest and Grand Port–Savanne in the southeast ([Wikipedia](https://en.wikipedia.org/wiki/Piton_de_la_Petite_Rivi%C3%A8re_Noire)).

| Peak | Height | Range | Role in the game |
| --- | --- | --- | --- |
| Piton de la Petite Rivière Noire | 828 m, highest point | Black River | Final big survey point, views across the whole south and west |
| Pieter Both | 820 m | Moka–Port Louis | Balanced boulder on a spire; rope-only summit, optional challenge |
| Le Pouce | 812 m | Moka–Port Louis | Easy thumb-shaped climb, first big northern viewpoint |
| Montagne Cocotte | about 780 m | Black River (south) | Misty rainforest summit, rare birds |
| Corps de Garde | about 720–740 m | West | Long cliff wall, survey of the western plain |
| Tourelle du Tamarin | 563 m | West | Lookout over Tamarin bay |
| Le Morne Brabant | 556 m | Southwest peninsula | Iconic rock above the lagoon; rope needed for the top |
| Lion Mountain | (check height) | Grand Port | First climb of the game, right above the camp |
| Trois Mamelles, Rempart | (check heights) | West | Distinctive skyline landmarks |

Heights from [Wikipedia](https://en.wikipedia.org/wiki/Le_Pouce) and [hilltopviews](https://hilltopviews.org.uk/countries.php?id=1480). The elevation data will set the true shapes either way.

### Rivers

Grand River South East is the longest river at 34 km. Next come Rivière du Poste (23 km), Grand River North West (22 km), Rivière La Chaux (22 km) and Rivière des Créoles (20 km) ([FEOW](https://www.feow.org/ecoregions/details/586)).

- **Rivers to model with flowing water:** Grand River South East, Grand River North West, Rivière du Poste, Rivière La Chaux, Rivière des Créoles, Black River (Grande Rivière Noire), Rivière Tamarin, Rivière des Galets, Rivière Savanne, Rivière du Rempart, Rivière du Poste de Flacq and Rivière des Lataniers.
- **Smaller streams:** draw the rest from the data as small creeks, mostly cosmetic.
- **Gameplay:** following a river from its mouth up to its source fills in that whole valley. Each main river counts as one map entry.

### Waterfalls

| Waterfall | Region | Notes |
| --- | --- | --- |
| Chamarel Falls | Southwest uplands | Highest on the island, about 83–100 m, over layered lava cliffs |
| Tamarind Falls (Seven Cascades) | Upper Tamarin river | At least seven falls linked by pools; tallest about 45 m |
| Cascade 500 Pieds | Below Plaine Champagne | Long drop into a hidden valley |
| Alexandra Falls | Black River Gorges edge, about 700 m up | Viewpoint over the gorges to the sea |
| Rochester Falls | Near Souillac, south coast | Widest fall, over column-shaped basalt |
| Grand River South East falls | River mouth, east coast | Reached by boat |
| Eau Bleue | Southeast uplands | Blue pool, good camp spot |
| Exil falls (with Léon and Cécile) | Tamarin canyon | Part of the Seven Cascades trail |

Sources: [Heritage Resorts](https://heritageresorts.mu/mauritius-island/best-waterfalls-mauritius), [Holidify](https://holidify.com/collections/waterfalls-in-mauritius), [Mauritius Attractions](https://mauritiusattractions.com/10-best-waterfalls-in-mauritius-i-403.html).

### Lakes, craters and marshes

- **Grand Bassin:** largest natural lake, in a crater on the plateau. A quiet, misty spot.
- **Bassin Blanc:** a round crater lake ringed by forest in the south.
- **Trou aux Cerfs:** a dry, forested crater about 605 m up, about 350 m across and 80–100 m deep ([Maurinet](https://www.maurinet.com/things-to-do/trou-aux-cerfs-volcano)). Its rim gives a 360° survey of the plateau.
- **Trou Kanaka:** a smaller crater near Grand Bassin.
- **Mare aux Songes:** a coastal marsh near Grand Port. Today it is the main dodo fossil site, so in the game it is the best place to see dodos.
- **Mare aux Vacoas:** an upland marsh in 1598 (today a reservoir).

### Coast, lagoon and islets

- **Reef and lagoon** ring most of the island. Breaks in the reef sit opposite the river mouths.
- **South coast (Gris Gris, Souillac):** little or no reef, cliffs and big surf. Walk along it; the boat is not allowed here.
- **Islets reachable by boat:**
  - Southeast: Île aux Aigrettes (dry forest, tortoises), Île de la Passe, Île aux Phares.
  - East: Île aux Cerfs, Île de l'Est.
  - Northeast: Île d'Ambre (mangroves).
  - North (open sea, late game): Coin de Mire, Flat Island, Gabriel Island, Round Island, Serpent Island. Round Island holds rare palms, boas and skinks.
  - Southwest: Île aux Bénitiers in the Le Morne lagoon.

### Coastline types

The coast must change around the island like the real one, not be beach all the way round. Use OpenStreetMap's beach, cliff and wetland data (see Technical plan) to place each type exactly; the table below is the overall plan.

| Stretch of coast | What it looks like | Reef and water |
| --- | --- | --- |
| South: Gris Gris, Souillac, toward Pointe aux Roches | Black basalt sea cliffs, grassy clifftops, small wild coves, sea caves | No reef: big waves hit the cliffs directly ([Air Mauritius](https://my.airmauritius.com/en/blog/beach/three-beautiful-beaches-of-the-mauritius-south-coast), [Lonely Planet](https://www.lonelyplanet.com/mauritius/south-mauritius/souillac-and-around/attractions/gris-gris-beach/a/poi-sig/1345667/355481)) |
| Southwest: Baie du Cap, Maconde | Rocky headlands, small coves, steep slopes to the sea | Patchy reef, rougher water |
| South: Bel Ombre, St Félix | Sandy beaches backed by forest | Reef and calm lagoon |
| Le Morne peninsula | Long white sand beaches under the Le Morne rock | Wide turquoise lagoon |
| West: Tamarin, Flic en Flac | Long sandy beaches, dunes, Tamarin river mouth | Reef, calm lagoon; surf at the river mouth |
| West: Albion, Pointe aux Caves | Low rocky cliffs, tide pools, small caves ([Hotels.com](https://is.hotels.com/go/mauritius/best-views-and-viewpoints-mauritius)) | Narrow lagoon |
| Northwest: Port Louis bay, Baie du Tombeau | Natural harbour, river mouths, mud and pebble shores | Sheltered bay |
| North: Trou aux Biches, Grand Baie, Pereybère | Sandy bays between rocky points | Reef and calm lagoon |
| North tip: Cap Malheureux | Black lava rock point | Open view to the northern islets |
| Northeast: Poudre d'Or, Roches Noires | Black lava rock shores, small sand pockets, springs from lava tubes, mangroves near Île d'Ambre | Reef and lagoon |
| East: Belle Mare, Palmar, Trou d'Eau Douce, Île aux Cerfs | Long white sand beaches, casuarina-free in 1598, low forest behind | Wide lagoon |
| East: Grand River South East mouth | Rocky gorge opening to the sea, waterfall | River mouth breaks the reef |
| Southeast: Grand Port bay, Blue Bay | Mangroves, mudflats, sandy coves, many islets | Wide lagoon, the fleet's anchorage |

Check each stretch on satellite images before sculpting. The beach and cliff types also drive which terrain textures are painted, which plants grow and which animals spawn there.

### Caves

Mauritius has real lava tube caves. Plaine des Roches in the northeast has the largest system, with underground water reaching the shore ([International Journal of Speleology](https://digitalcommons.usf.edu/ijs/vol27/iss1/9/)). Other cave areas include the central plateau (Vacoas, Curepipe, Trou aux Cerfs), Mont Blanc–Surinam near Bassin Blanc and a scatter in the south ([Mauritius Attractions](https://mauritiusattractions.com/lava-tube-caves-mauritius-i-454.html)). Pont Bon Dieu in the north-centre is another lava tube complex ([BirdLife](https://datazone.birdlife.org/site/factsheet/pont-bon-dieu-iba-mauritius/text)).

| Cave | Real or invented | Location | Content |
| --- | --- | --- | --- |
| Roches Noires tubes | Real | Northeast coast | Linked tubes, a cave lake, swiftlets nesting |
| Plaine des Roches system | Real, expanded | Northeast lava plain | Main cave zone: 5–6 linked tubes, one ending in a freshwater spring on the shore |
| Pont Bon Dieu tubes | Real | North-centre lowlands | Collapsed skylights with ferns |
| Plateau tube | Real area, invented cave | Below Trou aux Cerfs | Long tube between the crater and a hillside opening |
| Surinam tube | Real area, invented cave | Near Bassin Blanc | Short tube with a fruit-bat roost |
| Gorge grotto | Invented | Black River Gorges | Cave behind a waterfall curtain |
| Le Morne sea cave | Invented | Le Morne cliffs | Reached by boat at low tide |
| Gris Gris sea cave | Invented | South coast cliffs | Blowhole that sprays with each wave |
| Lion Mountain cave | Invented | Above Grand Port | First, short tutorial cave |

Caves count for map completion but are short, 2–10 minutes each, and always lit by the lantern.

### Survey regions

The map is split into 12 macro-regions with 3–4 survey cells each, about 40 cells in total.

| # | Macro-region | Key landmarks | Tools needed for full survey |
| --- | --- | --- | --- |
| 1 | Grand Port bay (start) | Camp, Lion Mountain, Rivière des Créoles, Mare aux Songes, Île aux Aigrettes | Journal, compass, then boat |
| 2 | East coast | Grand River South East estuary and falls, Bambous mountains, Île aux Cerfs | Boat |
| 3 | Northeast lava plains | Plaine des Roches, Roches Noires caves, Île d'Ambre mangroves | Lantern, boat |
| 4 | North coast and islets | Cap Malheureux, Coin de Mire, Flat, Gabriel, Round and Serpent islands | Boat (open-sea upgrade) |
| 5 | Northwest bay and Moka range | Natural harbour of Port Louis, Pieter Both, Le Pouce, Grand River North West gorge | Spyglass, rope |
| 6 | North-centre lowlands | Pont Bon Dieu caves, Rivière du Rempart | Lantern |
| 7 | Central plateau | Trou aux Cerfs, Mare aux Vacoas marsh, Grand Bassin, Trou Kanaka | Spyglass, machete |
| 8 | West coast and ranges | Corps de Garde, Rempart, Trois Mamelles, Tourelle du Tamarin, Tamarin bay | Spyglass, rope |
| 9 | Black River Gorges | Piton de la Petite Rivière Noire, Black River, Macchabée forest, Alexandra Falls, 500 Pieds | Machete, rope |
| 10 | Southwest | Le Morne Brabant, Chamarel Falls, coloured earths, Montagne Cocotte, Île aux Bénitiers | Rope, boat |
| 11 | South coast | Gris Gris cliffs, Rochester Falls, Rivière Savanne, Bel Ombre, Rivière des Galets | Lantern |
| 12 | Southeast uplands | Bassin Blanc, Eau Bleue, Rivière du Poste, Rivière La Chaux, Savanne range | Machete, lantern |

## Core loop and map-making

The loop is: spot something far away, walk to it, survey it, and draw it into the map. A new tool then opens the next kind of place.

### The map

- **Starts blank:** an old parchment with only a compass rose, the ships and the camp drawn on it.
- **Ink as you walk:** the area around the player (about 150 m) draws itself in pencil. These are rough lines.
- **Survey to finish:** a pencil area becomes final ink once its survey cell is surveyed. That happens either at a survey point (peak, cliff, crater rim) with the spyglass, or after walking 70% of the cell.
- **Landmarks are drawn as small sketches:** a peak, a waterfall, a cave mouth, a crater lake. To add one, stand within view and use the journal ("sketch" button, a 3-second animation).
- **Coastline:** walking or boating along the coast inks the shore. The reef line is added from the boat.
- **Style:** a Dutch chart of the 1590s, drawn by the player as they explore. See "The cartographer's map" in Art, audio and UI for the full look.

### Survey points

There are about 30 survey points on peaks, crater rims and cliffs. At each one:

1. Build a small stone cairn (one button). It becomes a fast-travel point.
2. Look through the spyglass. Landmarks in view get a small question mark on the map, showing where to go next.
3. The cells below are surveyed and turn to ink.

### Completion rules

| Category | Count | Needed to finish? |
| --- | --- | --- |
| Survey cells | about 40 | Yes, all |
| Main landmarks (peaks, falls, lakes, main caves, rivers) | about 60 | Yes, all |
| Minor landmarks (springs, odd rocks, wrecks, small caves) | about 60 | No |
| Creatures sketched | about 65 | No |
| Plants sketched | about 30 | No |
| Coastline inked | 100% | Yes, all, except the open north islets |

The map screen always shows progress (for example "Map 64% — 3 regions left"). Once every required item is done, the next return to camp starts the ending.

### Helping the player who gets stuck

- The compass needle can be set to point at the nearest un-surveyed cell.
- The captain at camp gives a hint about the least-explored region.
- Question marks from the spyglass never disappear until visited.

## Tools and progression

Nine tools open the island in stages, so the map grows outward from Grand Port. Every tool is period-correct for a 1598 ship, and none of them is a weapon.

| # | Tool | How you get it | What it opens | Feels like |
| --- | --- | --- | --- | --- |
| 1 | Journal and quill | Start | Map drawing, sketching landmarks, creatures and plants | Always open with one button |
| 2 | Compass | Start | North on screen; can point to a chosen map marker | Brass, needle wobbles near lava rock |
| 3 | Spyglass | Captain gives it after the first climb of Lion Mountain | Survey points, question marks on far landmarks; bird mode for sketching birds | Zoom with a soft blur at the edges |
| 4 | Machete | Old Portuguese wreck on the Mare aux Songes shore | Cut through marked thick bush: shortcuts, plateau forest, gorge paths | Swing clears a 2 m path that slowly regrows only for looks |
| 5 | Longboat | Crew finish repairing it at camp after 2 regions are surveyed | Lagoon, islets, river mouths, boat-only sea caves | Oars; calm inside the reef |
| 6 | Lantern | Quartermaster at camp once the player finds the first cave mouth | All caves | Warm light, never runs out |
| 7 | Rope and grapple | Wreck on the east coast, near the Grand River South East mouth | Climb marked cliffs: Le Morne, Pieter Both, gorge walls, crater sides | Throw at marked rocks or roots, then climb or abseil |
| 8 | Sail for the longboat | Final reward after 8 of 12 regions | Open sea past the reef to the northern islets | Faster boat; swell outside the reef |
| 9 | Hand lens | Ship's surgeon at camp gives it after your first creature sketch | Finding and sketching small life: snails, insects, millipedes, small geckos, the blind snake, orchids | Hold close to bark, leaves or rocks; a soft shimmer shows hidden life |

**Historical liberty:** the first telescopes were made in the Netherlands around 1608, ten years after the game. The spyglass is kept on purpose because surveying and birdwatching depend on it. The journal can call it a "new Dutch glass" to hint at this. Magnifying lenses did exist in 1598.

### Optional extras

- **Walking staff** (found at Trou aux Cerfs): faster walking on steep slopes.
- **Plant press** (camp, after 5 plants sketched): adds pressed-plant pages to the journal.
- **Coloured inks** (one hidden in each macro-region): colour the final map. Purely cosmetic.

### Order the player usually follows

1. Grand Port bay and Lion Mountain: journal, compass, hand lens, then spyglass.
2. Southeast marsh and coast: machete.
3. Lagoon and east coast: longboat, then rope.
4. Northeast caves and central plateau: lantern.
5. West ranges, Black River Gorges and the southwest: rope and machete.
6. North islets: sail. Then the ending.

The order is a suggestion. Most regions can be partly explored early, and only specific spots are locked behind a tool.

## Creatures, plants and the sketchbook

The sketchbook holds about 95 entries: about 65 creatures and 30 plants. Every one of them counts toward 100%, but none is needed to finish the map. Look-alike species share one model, changed by colour, size and small parts, so about 30 creature models and 14 plant models cover them all.

### How species are found and sketched

- **Bigger animals and plants:** hold the journal up while in view for about 3 seconds.
- **Birds:** use the spyglass in bird mode (short zoom, follows motion) to sketch birds high in the canopy or on cliffs.
- **Small life:** use the hand lens on bark, leaves, rocks and leaf litter. A soft shimmer shows where something small is hiding: snails, insects, geckos, millipedes, orchids.
- **Underwater life:** swim and dive in the lagoon and river pools, or look down from the longboat through clear water.
- **Behaviour pages:** some species get a second page for a special moment, such as a dodo on its nest, tortoises at a waterhole or turtles laying eggs at night.
- **Islet species on the main island:** in 1598 several reptiles that now survive only on islets, such as Telfair's skink and the Round Island boa, probably still lived on the main island too. They appear in both places, but are common only on the islets.

### Spawn rules: where each species can appear

Every species has a habitat rule, so a dodo never appears on the seabed or a summit, and a fish never appears on land. Spawning only happens at spots that pass all of its checks.

**Habitat zones** are worked out automatically from the terrain, then touched up by hand:

| Zone | Rule | Typical species |
| --- | --- | --- |
| Beach and coast | Land, 0–10 m above sea, sand or rock texture | Bouton's skink, turtle nests, seabirds, latanier palm |
| Mangrove and marsh | Painted marsh/mud texture, or flat ground under 5 m near a river mouth | Night heron, sheldgoose, duck, dodo, mangroves |
| Dry lowland forest | 0–300 m, west and north, slope under 25° | Dodo, tortoises, red rail, giant skink, ebony, bottle palm |
| Wet lowland forest | 0–300 m, east and south, slope under 25° | Dodo, red rail, grey parrot, lowland day gecko, paradise flycatcher |
| Upland forest | 300–700 m, slope under 35° | Pigeons, parrots, fody, white-eyes, snails, tambalacoque, tree ferns |
| Cliffs and summits | Over 600 m or slope over 40° | Kestrel, tropicbirds, trochetia, aloe (no ground animals) |
| Rivers and lakes | Inside water, depth 0.3–3 m | Eels, gobies, mullets, shrimp, ducks on the surface |
| Lagoon | Sea water inside the reef, depth 0.5–5 m | Turtles, dugong over seagrass, reef fish, coral |
| Open sea | Outside the reef, depth over 10 m | Whales, dolphins, frigatebirds overhead |
| Caves | Only inside cave scenes | Swiftlets, small bats, owl at the mouth, millipedes |
| Islets | Only on named islets | Round Island boa, Günther's gecko, Telfair's skink, seabird colonies |

**Checks for each spawn spot:**

1. **Height and slope:** read from Terrain3D at that spot. Land animals need a slope they can stand on (under about 30° for tortoises and dodos).
2. **Above or below water:** land animals must be above sea level and not inside a river or lake. Fish and dugongs must be inside water of the right depth.
3. **Ground type:** read from Terrain3D's painted texture at that spot, for example sand, forest floor or marsh.
4. **Navigation:** walking animals must be on the baked navigation mesh, so they never start inside rocks or on unreachable ledges.
5. **Perch points for birds:** birds spawn on hand-placed or auto-placed perches on trees, cliffs and rocks of the right zone, and fly between them.
6. **Time of day:** night species (owl, night heron, bats, lesser night gecko) only appear at dusk and night.
7. **Out of sight:** spawns happen 40–120 m from the player and behind them or out of view, and despawn when far away, so animals never pop in.

**How it is built:** during development a tool scans each region and saves a list of valid spawn spots per zone. At runtime the game picks from that saved list near the player, which is fast and always safe. Special spawns such as dodo nests, tortoise waterholes and turtle beaches are hand-placed. Wandering animals also stay inside their zone, so a dodo turns back at the edge of the forest instead of walking up a cliff or into the sea.

**Status** in the tables below: *Extinct*, *Threatened* (still alive but rare) or *Surviving*. Check each against the IUCN Red List before writing final in-game text.

### Birds (24 entries, 11 models)

| Species | Status | Where in the game | Model family |
| --- | --- | --- | --- |
| Dodo (Raphus cucullatus) | Extinct | Lowland forest, Mare aux Songes marsh, southeast coast | Dodo (unique) |
| Mauritius red rail (Aphanapteryx bonasia) | Extinct | Forest floor, everywhere | Rail (unique) |
| Broad-billed parrot (Lophopsittacus mauritianus) | Extinct | Upland forest | Parrot: large, dark, huge beak |
| Mauritius grey parrot (Psittacula bensoni) | Extinct | Lowland and upland forest | Parrot: medium, grey |
| Echo parakeet (Psittacula eques) | Threatened | Black River Gorges | Parrot: medium, green |
| Mauritius blue pigeon (Alectroenas nitidissimus) | Extinct | Upland forest canopy | Pigeon: blue, white and red |
| Pink pigeon (Nesoenas mayeri) | Threatened | Upland forest | Pigeon: pink and brown |
| Mauritius sheldgoose (Alopochen mauritiana) | Extinct | Marshes, Mare aux Vacoas | Waterfowl: large |
| Mauritius duck (Anas theodori) | Extinct | Marshes, crater lakes, river pools | Waterfowl: small |
| Mauritius night heron (Nycticorax mauritianus) | Extinct | River mouths, mangroves, at dusk | Heron (unique) |
| Mauritius kestrel (Falco punctatus) | Threatened | Gorge cliffs, Moka range | Raptor: small falcon |
| Mauritius owl (Mascarenotus sauzieri) | Extinct | Gorges and cave mouths, at night | Raptor: owl body |
| Mauritius cuckooshrike (Lalage typica) | Threatened | Upland forest | Songbird: medium, grey |
| Mauritius bulbul (Hypsipetes olivaceus) | Threatened | Upland forest | Songbird: medium, olive |
| Mauritius fody (Foudia rubra) | Threatened | Wet forest | Songbird: small, red head |
| Mascarene paradise flycatcher (Terpsiphone bourbonnensis) | Threatened | Plaine des Roches lowland forest | Songbird: small, long tail |
| Mauritius olive white-eye (Zosterops chloronothos) | Threatened | Wet upland forest | Songbird: tiny, olive |
| Mauritius grey white-eye (Zosterops mauritianus) | Surviving | Everywhere | Songbird: tiny, grey |
| Tropicbirds (white-tailed, red-tailed) | Surviving | Cliffs, northern islets | Seabird: slim, long tail streamers |
| Petrels and shearwaters | Surviving | Round Island, northern islets | Seabird: slim |
| Terns and noddies | Surviving | Islets, reef edge | Seabird: slim, small |
| Boobies | Surviving | Islets | Seabird: large |
| Frigatebirds | Surviving | Soaring over the north coast | Seabird: large, forked tail |
| Mascarene swiftlet (added) | Surviving | Lava tubes | Songbird: small, swift shape |

### Reptiles (17 entries, 5 models)

| Species | Status | Where in the game | Model family |
| --- | --- | --- | --- |
| Saddle-backed giant tortoise (Cylindraspis inepta) | Extinct | Dry lowlands, Île aux Aigrettes | Tortoise: saddle shell |
| Domed giant tortoise (Cylindraspis triserrata) | Extinct | Dry west and north lowlands, waterholes | Tortoise: domed shell |
| Mauritius giant skink (Leiolopisma mauritiana) | Extinct | Lowland forest floor | Skink: very large |
| Telfair's skink (Leiolopisma telfairii) | Threatened | Round Island, rare on the mainland | Skink: large |
| Bojer's skink (Gongylomorphus bojerii) | Threatened | Islets, coastal rocks | Skink: small, bronze |
| Bouton's skink (Cryptoblepharus boutonii) | Surviving | Coastal rocks at the splash zone | Skink: small, slim |
| Ornate day gecko (Phelsuma ornata) | Surviving | Palms, coastal forest | Gecko: green with blue and red |
| Blue-tailed day gecko (Phelsuma cepediana) | Surviving | Upland forest | Gecko: green with blue tail |
| Lowland forest day gecko (Phelsuma guimbeaui) | Threatened | Lowland forest | Gecko: green with red spots |
| Günther's gecko (Phelsuma guentheri) | Threatened | Round Island, palms | Gecko: large, grey-brown |
| Lesser night gecko (Nactus coindemirensis) | Threatened | Islets, under rocks at night | Gecko: small, brown |
| Round Island boa (Casarea dussumieri) | Threatened | Round Island palm litter, rare on the mainland | Snake: slim boa |
| Round Island burrowing boa (Bolyeria multocarinata) | Extinct | Round Island, in loose soil | Snake: slim boa, darker |
| Mauritian blind snake (Typhlops cariei) | Extinct | Leaf litter, found with the hand lens | Snake: tiny, worm-like |
| Green sea turtle | Threatened | Lagoon, nests on quiet beaches at night | Sea turtle |
| Hawksbill sea turtle | Threatened | Reef edge, coral | Sea turtle: patterned shell |

### Mammals (5 entries, 3 models)

| Species | Status | Where in the game | Model family |
| --- | --- | --- | --- |
| Mauritian flying fox (Pteropus niger) | Threatened | Forest roosts, Surinam tube, flies at dusk | Fruit bat: large |
| Lesser Mascarene flying fox (Pteropus subniger) | Extinct | Hollow trees, caves | Fruit bat: smaller, reddish |
| Mauritian tomb bat (Taphozous mauritianus) | Surviving | Cliff cracks, cave mouths | Small bat |
| Mascarene free-tailed bat (Mormopterus acetabulosus) | Surviving | Caves, hunts at dusk | Small bat: darker |
| Dugong (Dugong dugon) | Gone from Mauritius | Seagrass in the lagoon, rare | Dugong (unique) |

### Small life and freshwater (14 entries, 8 models)

| Species | Where in the game | Model family |
| --- | --- | --- |
| Land snails: Tropidophora | Forest floor, hand lens | Snail: shell variant 1 |
| Land snails: Pachystyla | Upland forest, hand lens | Snail: shell variant 2 |
| Land snails: Gonospira | Tree bark, hand lens | Snail: shell variant 3 |
| Mauritian giant millipede | Damp forest floor, caves | Millipede |
| Native stick insect | Shrubs, hand lens | Stick insect |
| Butterflies (3 kinds) | Clearings, flowers | Butterfly: 3 wing patterns |
| Beetles (2 kinds) | Bark, dead wood | Beetle: 2 colours |
| Freshwater eel | River pools, under waterfalls | Eel |
| Gobies | Fast streams, clinging to rocks | Small fish |
| Mullets | River mouths | Small fish: larger, silver |
| Native freshwater shrimp | Clear streams | Shrimp |

### Sea extras (added, not on the original list)

| Creature | Where | Model family |
| --- | --- | --- |
| Humpback whale | Open sea off the west and south, breaches in the distance | Whale |
| Spinner dolphin | Tamarin bay, follows the longboat | Dolphin |
| Reef fish, coral, giant clams | Lagoon | Fish school, coral set |

### Plants (about 30 entries, 14 models)

Plants follow the same habitat zones, placed with Terrain3D's instancer using painted density masks per zone, so mangroves only grow at river mouths and tree ferns only in the wet uplands.

**Hardwood and canopy trees**

| Species | Where | Model family |
| --- | --- | --- |
| Black ebony (Diospyros tessellaria) | Lowland and mid forest | Hardwood: dark trunk, small leaves |
| Tambalacoque / dodo tree (Sideroxylon grandiflorum) | Upland forest, big fruit on the ground | Hardwood: tall, large fruit |
| Bois de natte (Labourdonnaisia glauca, L. calophylloides) | Upland forest | Hardwood: tall, straight trunk |
| Tatamaka (Calophyllum euryphyllum) | Upland forest | Hardwood: glossy wide leaves |
| Makak (Mimusops maxima) | Upland forest | Hardwood: tall, rounded crown |
| Colophane (Canarium paniculatum) | Upland forest, resin on bark | Hardwood: pale trunk |
| Olive wood (Cassine orientalis) | Mid forest | Hardwood: small, twisted |
| Bois d'olive (Olea lancea) | Dry lowlands | Hardwood: small, narrow leaves |
| Mauritian ironwood (Sideroxylon puberulum) | Dry west | Hardwood: dense, grey trunk |
| Mangroves (Rhizophora mucronata, Bruguiera gymnorhiza) | River mouths, Grand Port bay, Île d'Ambre | Mangrove: 2 root styles |

**Palms and pandanus**

| Species | Where | Model family |
| --- | --- | --- |
| Hurricane palm (Dictyosperma album) | Coastal and lowland forest | Feather palm |
| Tectiphiala / dodo palm (Tectiphiala ferox) | Upland marshy forest | Feather palm: spiny trunk |
| Bottle palm (Hyophorbe lagenicaulis) | Round Island, dry coast | Swollen-trunk palm: bottle shape |
| Spindle palm (Hyophorbe verschaffeltii) | Dry lowlands | Swollen-trunk palm: spindle shape |
| Latanier palm (Latania loddigesii) | Dry coast, northern islets | Fan palm |
| Vacoas / screw pines (Pandanus utilis, P. vandermeerschii, P. barklyi) | Streams, marshes, coast | Pandanus: 3 sizes and leaf colours |

**Shrubs, ferns and flowers**

| Species | Where | Model family |
| --- | --- | --- |
| Trochetia / boucle d'oreille (Trochetia boutoniana and others) | Cliffs and ridges, Le Morne | Flowering shrub: hanging bell flowers |
| Wild hibiscus | Forest edges | Flowering shrub: open flowers |
| Bois clou (Eugenia species) | Mid forest | Small-leaf shrub |
| Café marron (Coffea myrtifolia, C. macrocarpa) | Upland forest | Small-leaf shrub: red berries |
| Tree fern (Cyathea borbonica) | Wet uplands, gorges | Tree fern |
| Bird's nest fern (Asplenium nidus) | On trunks and rocks, wet forest | Nest fern |
| Native orchids (Angraecum, Jumellea, Aeranthes) | On trunks, hand lens | Orchid: 3 flower shapes and colours |
| Native aloe (Lomatophyllum / Aloe purpurea) | Dry rocky slopes | Aloe |

**Background only (not sketched):** mosses, lichens, grasses, sedges and vines. They fill the ground and trunks but don't count toward 100%.

## Player, controls and world rules

**The player** is a young apprentice cartographer, about 17, with no voice acting. Short journal lines in the first person carry their personality.

### Movement

- Walk, jog and sprint with no stamina meter. Sprint is just faster.
- Climb steep but walkable slopes up to about 45°; anything steeper needs the rope at marked points.
- Wade, swim and dive in the lagoon, crater lakes and river pools to see fish, coral, turtles and dugongs. A breath meter shows while underwater; when it runs out, health drains (see Health below). Swimming outside the reef is not possible: a wave washes the player back to the beach.
- Long falls cost health (see Health below). Short drops are always safe.

### Controls (gamepad and keyboard)

| Action | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Move | WASD | Left stick |
| Look | Mouse | Right stick |
| Sprint | Shift | Left stick press |
| Jump / climb | Space | A |
| Use tool | Left click | Right trigger |
| Tool wheel | Q (hold) | Left bumper (hold) |
| Journal / map | M or Tab | Back / View |
| Sketch | E (hold) | X (hold) |
| Camp / rest | R at a campfire | Y |

### Camera

Third-person over the shoulder by default, with an optional first-person mode. Spyglass and sketch views are always first person.

### Camps and fast travel

Fast travel exists so the player never has to walk the same ground twice. Explore the centre, head north, then jump straight back to the centre to set off south.

- **Travel points:** the main camp at Grand Port, campfires (1–2 per macro-region, about 20) and survey cairns (about 30). Each one unlocks the first time the player reaches it.
- **How to travel:** open the map, pick any unlocked point, confirm. A dotted ink line draws itself along the route on the map, the screen fades, and the player arrives. In-game time moves forward by a few hours depending on distance.
- **When it's allowed:** anywhere on land and outside caves. Not while underwater, falling or climbing a rope.
- **The longboat comes too:** after travelling, the boat waits at the nearest shore, so lagoon trips don't need a long row back.
- **Region shortcut:** once a macro-region is fully surveyed, its name on the map can be clicked to go to its main campfire.
- **Camps** are also where you rest to save and pass time, and the Grand Port camp stays the hub: captain (hints), quartermaster and surgeon (tools), crew chatter.

### Health

Health is a simple safety net, not a challenge. Nothing in the world attacks you, and there is no food or water to manage.

| Rule | Value (to tune in playtests) |
| --- | --- |
| Health | 100 points |
| Only two sources of damage | Falls and running out of breath underwater |
| Falls | Under 5 m: no damage. 5–20 m: damage grows with height. Over about 25 m: health drops to 0 |
| Breath underwater | About 30 seconds of air, then 10 health per second until you surface |
| Healing | Starts after 8 seconds with no damage; full health again in about 20 seconds |
| Resting at a campfire | Heals fully at once |
| At 0 health | Screen fades like an ink blot; you wake at the nearest unlocked camp or cairn |
| What you lose | Nothing. Map, sketches and tools are all kept; only the walk back |

**On screen:** no health bar most of the time. When hurt, the screen edges fade to a sepia, inked look and a small compass-rose ring appears at the bottom and fills back up as you heal. Underwater, a ring of air bubbles shows breath. An option in settings keeps both always visible.

**Journal touch:** after waking at camp, the journal adds a short, light-hearted line such as "Note to self: the cliffs at Le Morne are higher than they look."

### Time and weather

- **Day–night cycle:** one full day takes about 40 minutes. Night is dark but walkable under moon and stars. Some creatures only show at dusk or night.
- **Weather by region:** the dry west is mostly sunny. The east and plateau get showers and mist that roll in and out. The upland plateau is cooler, with mist in the morning.
- **No weather danger:** rain only changes visuals and sound, plus a wet look via Terrain3D's wetness painting.
- **Tides:** a simple two-state tide (high/low) that changes each in-game day. It only matters for the sea caves.

## Technical plan

The game is built in Godot 4 with the [Terrain3D](https://github.com/TokisanGames/Terrain3D) plugin: a C++ GDExtension terrain system that supports worlds up to 65.5 × 65.5 km, 32 textures, sculpting, holes, texture and wetness painting, foliage instancing, and heightmap import from tools like Gaea and World Machine.

### Getting the real island in

**Is there a ready-made 3D Mauritius?** Not one you can drop into a game. But all the pieces exist for free: real elevation data for the mountains and valleys, plus OpenStreetMap for the coastline, beaches, cliffs, rivers, waterfalls, peaks and place names. Combined, they make a true 3D atlas of the island. Google Earth's 3D view is great for checking shapes, but its data can't be exported or used in a game, so use it only as a visual reference.

| What you need | Free source | How it's used |
| --- | --- | --- |
| Elevation (mountains, valleys, coast heights) | Copernicus GLO-30 DEM, 30 m, downloaded for a box around Mauritius from [OpenTopography](https://opentopography.org/node/3557) as a GeoTIFF with a free account | The base heightmap |
| Backup elevation | SRTM or NASADEM, also 30 m | Compare and fill gaps |
| Coastline, beaches, cliffs, wetlands, rivers, lakes, peaks, waterfalls, islets and names | OpenStreetMap (QGIS QuickOSM plugin, or a Geofabrik download). Useful tags: natural=coastline, beach, cliff, wetland, peak, water; waterway=river, stream, waterfall | Masks for painting sand, cliff rock and marsh; river paths; exact landmark positions |
| Reef line and lagoon shape | Allen Coral Atlas reef maps and Sentinel-2 satellite images in the Copernicus Browser | Sculpting the reef ring and lagoon depth |
| Open-sea floor | GEBCO global seafloor data (coarse) | Deep water outside the reef |
| Shape checking | Google Earth 3D, photos | Visual reference only |

**Two notes on the elevation data:**

- Copernicus GLO-30 is free for everyone, but if you change it and share the result you must credit it: "produced using Copernicus WorldDEM-30 © DLR e.V." ([Google Earth Engine catalog](https://developers.google.com/earth-engine/datasets/catalog/COPERNICUS_DEM_GLO30_2024_1?authuser=6)). OpenStreetMap data also needs a credit in the game's credits.
- Copernicus is a surface model: it includes buildings and treetops ([AWS Open Data](https://registry.opendata.aws/copernicus-dem/)). Smooth out towns like Port Louis and Curepipe, and expect forests to look a few metres higher than the ground really is.

**Steps:**

1. **Download** the Copernicus GeoTIFF for Mauritius from OpenTopography.
2. **Open it in QGIS (free)** with the OpenStreetMap layers on top. Crop to the island plus about 2 km of sea. Reproject to UTM zone 40S (EPSG:32740) so one unit = one metre.
3. **Fix the 1598 changes:** flatten towns, refill reservoirs as valleys or marshes (see "Undoing the modern landscape").
4. **Sharpen the coast:** use the OSM cliff lines to steepen cliffs like Gris Gris, and the beach areas to make gentle sand slopes.
5. **Add detail:** upscale to the target spacing, then run it through Gaea or World Machine for erosion and small detail, keeping the large shapes locked so peaks and valleys stay real.
6. **Lagoon and reef:** sculpt by hand at 1–3 m depth inside the reef ring, using the reef maps and satellite images as a guide.
7. **Export masks** from the OSM layers as images: beach, cliff, wetland, river, forest. Use them to paint Terrain3D textures, place foliage and set spawn zones.
8. **Export the heightmap as EXR or R16.** Terrain3D recommends EXR with real height values, or R16 with the min/max heights noted. 8-bit PNG gives terracing ([Terrain3D docs](https://terrain3d.readthedocs.io/en/latest/docs/import_export.html)).
9. **Import** with Terrain3D's importer scene. Region size must be larger than the image width divided by 32, because the world holds at most 32 × 32 regions ([Terrain3D docs](https://terrain3d.readthedocs.io/en/latest/docs/import_export.html)).
10. **Place landmarks** (peaks, waterfalls, caves, survey points) from the OSM positions, so each one sits exactly where it is in real life.

**Shortcut for a quick first look:** the BlenderGIS add-on for Blender can pull real elevation and OpenStreetMap data straight into Blender. It's handy to preview the island in 3D before setting up the full QGIS workflow.

### Scale and memory

| Vertex spacing | Image width for 65 km | Region size needed | Detail | Verdict |
| --- | --- | --- | --- | --- |
| 1 m | 65,000 px | 2048 | Very fine | Too heavy for one person and most PCs |
| 2 m | 32,500 px | 1024 | Fine | Possible, test memory first |
| 4 m | 16,250 px | 512 | Good, add rocks and meshes for detail | Recommended starting point |

Only regions with land or lagoon are needed; open-sea regions are left empty, so roughly 500–600 regions are active. These are estimates. Build a test of one macro-region in week one and measure memory and load time before committing.

### Terrain texturing (up to 32 textures)

Plan about 14: beach sand, coral sand, black basalt rock, red-brown lava soil, dry grass, lush grass, forest floor, moss, mud and marsh, wet rock for rivers, cliff rock, crater ash, coloured earths of Chamarel, and reef rock under water. Use Terrain3D's color painting for variety and wetness painting for river banks and rain.

### Foliage

- **Terrain3D instancer** for grass, ferns, small palms, rocks and shrubs, with its built-in LOD and shadow impostor.
- **Trees:** ebony, palms, tree ferns and mangroves as instanced meshes with 3–4 LODs. Keep the forest dense near the player and use billboards or impostors far away.
- **Density by region:** dry western forest is sparse and the wet uplands are dense.

### Water

- **Ocean and lagoon:** one large water plane with a shader that changes colour with depth: turquoise lagoon, deep blue past the reef, white foam on the reef edge.
- **Rivers:** spline-based meshes with flowing water, laid along the river beds in the data. Use a Godot river addon or write a simple spline tool.
- **Waterfalls:** hand-placed meshes with scrolling textures, mist particles and sound.
- **Lakes:** flat water planes in the craters.

### Caves

A heightmap cannot have overhangs. Each cave uses a Terrain3D hole at its entrance, and the cave itself is a separate mesh modelled in Blender and placed below. Keep each cave in its own scene, loaded only when the player is near.

### Gameplay systems

| System | How |
| --- | --- |
| Map reveal | A fog texture over the whole island, painted as the player moves; survey cells stored as a list of polygons |
| Map art | The final map is a pre-painted parchment image; reveal masks uncover it in ink |
| Landmarks and creatures | Each is a scene with a trigger area and a data resource (name, journal text, sketch image) |
| Tools | A state machine per tool; marked grapple points and cuttable bushes as their own scenes |
| Animals | Simple state machines (wander, approach player, flee, rest); NavigationAgent3D on baked navmeshes per region |
| Save | One file: revealed map mask, list of found landmarks and creatures, tools, player position |
| Streaming | Animals, caves, waterfalls and heavy props loaded per macro-region based on distance |

### Target hardware

Aim for 60 fps at 1080p on a mid-range PC (for example a GTX 1660 or RX 6600 class card) with a medium preset. Steam Deck is a stretch goal.

## Art, audio and UI

### Visual style

**Overall feel: adventure.** The player is the first person to map an unknown island. The mood is wonder and discovery: wide reveals from peaks, the roar of a hidden waterfall, a dark cave mouth, a dodo stepping out of the ferns. It is still calm and safe, but it should feel like an expedition, not a stroll.

- **Painterly realism:** real shapes and lighting with softened textures and rich colour, rather than photoreal. This hides the limits of a solo art budget and ages well.
- **Colour by region:** golden and dry in the west, deep green and misty on the plateau, black lava and turquoise water in the northeast, white surf and dark cliffs in the south.
- **Light:** strong tropical sun, long golden evenings, clear starry nights with the Milky Way.
- **Assets:** use free CC0 sources (Poly Haven, ambientCG) for textures, rocks and some plants; model the endemic animals and plants by hand or commission them.

### Journal and map

- The journal and map are the main UI. They look like an aged parchment book and a chart unrolled on a wooden table.
- The in-world screen is clean: no minimap. A small compass appears at the top only when the compass is equipped. Health and breath show only when needed (see Health).
- Pop-ups are handwritten notes that fade in at the side of the screen ("Sketched: Dodo").

### The cartographer's map

Opening the map should feel like unrolling a real Dutch chart of the 1590s, the era of mapmakers like Plancius and Hondius. A real drawing of Warwijck's harbour from this same 1598 voyage, by Heyndrick Jolinck, is a good reference ([Atlas of Mutual Heritage](https://www.atlasofmutualheritage.nl/en/id/5878)).

- **Opening:** the camera looks down at a table. The chart unrolls, held flat by a brass compass, an inkwell and a pebble. Pages rustle; the quill rests at the side.
- **Paper:** cream parchment with stains, fold lines and slightly uneven edges. Undiscovered land is blank paper.
- **Drawing style:** mountains drawn as small shaded hills in side view, forests as clusters of tiny tree symbols, rivers as double ink lines, marshes as tufts of grass, cliffs with hatching, coastline with fine shading toward the sea.
- **Sea:** rhumb lines (straight lines radiating from compass roses) across the water, a large decorated compass rose, sailing ships, a whale or sea creature doodle, and depth numbers in the bays the boat has visited.
- **Title cartouche:** a scrolled frame in one corner with the island's name in Latin-style lettering, for example "MAURITIUS INSULA", and the year 1598. It fills in at the end of the game.
- **Scale bar:** a bar in Dutch miles with a pair of dividers drawn on it.
- **Colour:** plain ink while exploring. Once a region is fully surveyed, it gets a soft watercolour wash (green forest, ochre dry land, blue lakes), like the hand-coloured maps of the time.
- **Labels:** hand-lettered names in the player's handwriting; landmark sketches appear as tiny drawings next to them.
- **New discoveries:** when the map updates, the ink is drawn on in a quick animation with a quill-scratch sound, and the new part is still wet and glossy for a moment.
- **Interaction:** zoom with a magnifying glass over the paper, place a small pin to set the compass target, and pick a camp or cairn to fast-travel.
- **Ending:** the finished map is shown in full colour with the cartouche complete, then saved as an image the player can keep.

### Audio

- **Ambience is the soundtrack:** wind, surf on the reef, birds by region, rain on leaves, waterfalls that get louder as you approach, cave drips and echoes.
- **Music:** gentle, sparse pieces using period-style instruments (lute, recorder, viol) mixed with soft ambient pads. Music plays at discoveries, at survey points and at camp, then fades out.
- **Creature sounds:** each species gets its own call, so players can find animals by ear.
- **Journal sounds:** quill scratching, pages turning, the cairn stones clicking.

### Accessibility

- Remappable controls, hold-to-toggle options, subtitles for all journal and crew lines.
- Motion settings: camera bob off, field-of-view slider.
- Colour-blind-friendly map markers using shapes as well as colours.

## Production roadmap, risks and open questions

With no deadline, the plan is a fixed order of phases, not dates. The most important step is a small, fun Grand Port slice before building the whole island.

&#91;embedded content: solo roadmap · 6 phases, 3 gates\]

Each phase ends with something playable. If a gate fails, fix it before moving on rather than adding more content.

### First steps

- [ ] Install Godot 4 and Terrain3D; run the Terrain3D demo scene
- [ ] Download Copernicus GLO-30 tiles for Mauritius and open them in QGIS
- [ ] Export the Grand Port area as EXR and import it into Terrain3D
- [ ] Add a walking character and test the map-reveal fog texture
- [ ] Make one dodo: a simple model, wander and approach behaviour, one sketch page

### Risks

| Risk | Effect | Plan |
| --- | --- | --- |
| Full island uses too much memory | Crashes or long loads | Test early, use 4 m spacing, drop empty sea regions |
| Too much content for one person | Never finished | Finish region by region; ship with fewer, richer regions if needed |
| Large map feels empty | Boring walks | Something to find every 1–2 minutes; shorten walks with cairns and the boat |
| Dense forest hurts frame rate | Low fps | Strong LODs, impostors, fog in the uplands to limit view distance |
| Historical or species errors | Lost trust from Mauritian players | Check sources; ask a Mauritian historian or naturalist to review text |
| Modelling many endemic animals | Slow art work | Start with 10 key species; add the rest as updates |

### Open questions

- Final name of the game?
- First-person or third-person as the default camera?
- Should real Dutch place names appear as an option, or only player-given names?
- Release on PC only, or also Steam Deck?
- Add a free-roam mode after the ending, so the player can keep exploring?

### Sources

- [Terrain3D on GitHub](https://github.com/TokisanGames/Terrain3D) and [Terrain3D import docs](https://terrain3d.readthedocs.io/en/latest/docs/import_export.html)
- [History of Mauritius](https://en.wikipedia.org/wiki/History_of_Mauritius), [Dutch Mauritius](https://en.wikipedia.org/wiki/Dutch_Mauritius), [Huygens VOC voyage record](https://resources.huygens.knaw.nl/das/detailVoyage/91064)
- [Geography of Mauritius](https://en.wikipedia.org/wiki/Geography_of_Mauritius), [Piton de la Petite Rivière Noire](https://en.wikipedia.org/wiki/Piton_de_la_Petite_Rivi%C3%A8re_Noire), [Le Pouce](https://en.wikipedia.org/wiki/Le_Pouce)
- [Freshwater Ecoregions: Mascarenes](https://www.feow.org/ecoregions/details/586)
- [Lava caves of Mauritius](https://digitalcommons.usf.edu/ijs/vol27/iss1/9/), [Mauritius lava tubes](https://mauritiusattractions.com/lava-tube-caves-mauritius-i-454.html)
- [Waterfalls of Mauritius](https://heritageresorts.mu/mauritius-island/best-waterfalls-mauritius)
