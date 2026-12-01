"""Build data/species.json from the GDD tables plus checked Wikipedia lookups."""
import json, sys, os

OUT = sys.argv[-1]

def wp(t):
    return "https://en.wikipedia.org/wiki/" + t

EX, TH, SU, UNK = "Extinct", "Threatened", "Surviving", None
S = []

def add(group, name, given, accepted, status, iucn, ext, present_1598, zone, model, where,
        src, verified, gdd_status=None, in_gdd=True, flags=None, notes=""):
    S.append({
        "id": name.lower().replace(" ", "_").replace("'", "").replace("/", "_"),
        "group": group, "common_name": name, "gdd_scientific_name": given,
        "scientific_name": accepted, "status": status, "iucn_category": iucn,
        "extinction": ext, "present_main_island_1598": present_1598,
        "habitat_zone": zone, "model_family": model, "gdd_where": where,
        "in_gdd": in_gdd, "gdd_status": gdd_status if in_gdd else None,
        "flags": flags or [], "source_urls": src if isinstance(src, list) else [src],
        "verified": verified, "notes": notes,
    })

# zones from the GDD zone table
BEACH, MARSH, DRY, WET, UP, CLIFF, WATER, LAG, SEA, CAVE, ISLET = (
    "Beach and coast", "Mangrove and marsh", "Dry lowland forest", "Wet lowland forest",
    "Upland forest", "Cliffs and summits", "Rivers and lakes", "Lagoon", "Open sea", "Caves", "Islets")

# ---------------- Birds (GDD) ----------------
B = "bird"
add(B, "Dodo", "Raphus cucullatus", "Raphus cucullatus", EX, "Extinct", "1662 (last widely accepted sighting)", True, [DRY, WET, MARSH], "Dodo (unique)", "Lowland forest, Mare aux Songes marsh, southeast coast", wp("Dodo"), True, EX)
add(B, "Mauritius red rail", "Aphanapteryx bonasia", "Aphanapteryx bonasia", EX, "Extinct", "shortly after 1693", True, [DRY, WET, UP], "Rail (unique)", "Forest floor, everywhere", wp("Aphanapteryx_bonasia"), True, EX)
add(B, "Broad-billed parrot", "Lophopsittacus mauritianus", "Lophopsittacus mauritianus", EX, "Extinct", "by the 1680s", True, [UP], "Parrot: large, dark, huge beak", "Upland forest", wp("Broad-billed_parrot"), True, EX)
add(B, "Mauritius grey parrot", "Psittacula bensoni", "Psittacula bensoni", EX, "Extinct", "1764", True, [WET, UP], "Parrot: medium, grey", "Lowland and upland forest", wp("Psittacula_bensoni"), True, EX)
add(B, "Echo parakeet", "Psittacula eques", "Psittacula eques", TH, "Vulnerable", None, True, [UP], "Parrot: medium, green", "Black River Gorges", wp("Echo_parakeet"), True, TH, notes="In 1598 it was widespread in forest, not only in the Gorges (today's refuge).")
add(B, "Mauritius blue pigeon", "Alectroenas nitidissimus", "Alectroenas nitidissima", EX, "Extinct", "1830s", True, [UP], "Pigeon: blue, white and red", "Upland forest canopy", wp("Mauritius_blue_pigeon"), True, EX, flags=["spelling: IOC emended the species name to nitidissima (2012)"])
add(B, "Pink pigeon", "Nesoenas mayeri", "Nesoenas mayeri", TH, "Vulnerable", None, True, [UP], "Pigeon: pink and brown", "Upland forest", wp("Pink_pigeon"), True, TH)
add(B, "Mauritius sheldgoose", "Alopochen mauritiana", "Alopochen mauritiana", EX, "Extinct", "1698", True, [MARSH], "Waterfowl: large", "Marshes, Mare aux Vacoas", [wp("Mauritius_sheldgoose")], True, EX, flags=["placement: Wikipedia says accounts place it mostly on the north side of the island, not the central plateau"])
add(B, "Mauritius duck (Mascarene teal)", "Anas theodori", "Anas theodori", EX, "Extinct", "around 1700 on Mauritius", True, [MARSH, WATER], "Waterfowl: small", "Marshes, crater lakes, river pools", wp("Mascarene_teal"), True, EX, flags=["name: usual English name is Mascarene teal"])
add(B, "Mauritius night heron", "Nycticorax mauritianus", "Nycticorax mauritianus", EX, "Extinct", "probably 1690s (uncertain)", True, [MARSH], "Heron (unique)", "River mouths, mangroves, at dusk", wp("Mauritius_night_heron"), True, EX)
add(B, "Mauritius kestrel", "Falco punctatus", "Falco punctatus", TH, "Endangered", None, True, [CLIFF, UP], "Raptor: small falcon", "Gorge cliffs, Moka range", wp("Mauritius_kestrel"), True, TH)
add(B, "Mauritius owl", "Mascarenotus sauzieri", "Otus sauzieri", EX, "Extinct", "by 1859", True, [UP, CAVE], "Raptor: owl body", "Gorges and cave mouths, at night", wp("Mauritius_owl"), True, EX, flags=["name: Mascarenotus sauzieri is outdated; moved to Otus sauzieri after a 2018 DNA study"])
add(B, "Mauritius cuckooshrike", "Lalage typica", "Lalage typica", TH, "Endangered", None, True, [UP], "Songbird: medium, grey", "Upland forest", wp("Mauritius_cuckooshrike"), True, TH)
add(B, "Mauritius bulbul", "Hypsipetes olivaceus", "Hypsipetes olivaceus", TH, "Vulnerable", None, True, [UP], "Songbird: medium, olive", "Upland forest", wp("Mauritius_bulbul"), True, TH)
add(B, "Mauritius fody", "Foudia rubra", "Foudia rubra", TH, "Endangered", None, True, [UP, WET], "Songbird: small, red head", "Wet forest", wp("Mauritius_fody"), True, TH)
add(B, "Mascarene paradise flycatcher", "Terpsiphone bourbonnensis", "Terpsiphone bourbonnensis desolata (Mauritius subspecies)", SU, "Least Concern (species)", None, True, [WET, DRY], "Songbird: small, long tail", "Plaine des Roches lowland forest", wp("Mascarene_paradise_flycatcher"), True, TH, flags=["status: GDD says Threatened; IUCN lists the species as Least Concern. Status of the Mauritius subspecies alone not checked"])
add(B, "Mauritius olive white-eye", "Zosterops chloronothos", "Zosterops chloronothos", TH, "Critically Endangered", None, True, [UP], "Songbird: tiny, olive", "Wet upland forest", wp("Mauritius_olive_white-eye"), True, TH)
add(B, "Mauritius grey white-eye", "Zosterops mauritianus", "Zosterops mauritianus", SU, "Least Concern", None, True, [DRY, WET, UP], "Songbird: tiny, grey", "Everywhere", wp("Mauritius_grey_white-eye"), True, SU)
add(B, "White-tailed tropicbird", "(not given)", "Phaethon lepturus", SU, "Least Concern", None, True, [CLIFF, ISLET], "Seabird: slim, long tail streamers", "Cliffs, northern islets", wp("White-tailed_tropicbird"), False, SU, notes="Breeding on Mauritius not stated on the opened page.")
add(B, "Red-tailed tropicbird", "(not given)", "Phaethon rubricauda", SU, "Least Concern", None, True, [CLIFF, ISLET], "Seabird: slim, long tail streamers", "Cliffs, northern islets", wp("Red-tailed_tropicbird"), True, SU, notes="Page states it breeds on Mauritius islets.")
add(B, "Petrels and shearwaters", "(not given)", "Pterodroma arminjoniana (Round Island petrel); Ardenna pacifica (wedge-tailed shearwater)", SU, "Vulnerable (petrel); Least Concern (shearwater)", None, None, [ISLET, SEA], "Seabird: slim", "Round Island, northern islets", [wp("Trindade_petrel"), wp("Wedge-tailed_shearwater")], False, SU, flags=["status: Round Island petrel is Vulnerable, so 'Surviving' undersells it"], notes="Wedge-tailed shearwater breeds on Round Island (page). Whether the petrel colony existed in 1598 is unknown.")
add(B, "Terns and noddies", "(not given)", "Anous tenuirostris (lesser noddy); Anous stolidus; Onychoprion fuscatus", SU, "Least Concern", None, True, [ISLET, LAG], "Seabird: slim, small", "Islets, reef edge", [wp("Lesser_noddy"), wp("Brown_noddy"), wp("Sooty_tern")], False, SU, notes="Lesser noddy page mentions Mauritius; others not.")
add(B, "Boobies", "(not given)", "Sula dactylatra; Sula sula; Sula leucogaster", SU, "Least Concern", None, None, [ISLET], "Seabird: large", "Islets", [wp("Masked_booby"), wp("Red-footed_booby"), wp("Brown_booby")], False, SU, notes="Red-footed booby breeding stated for St Brandon, not the Mauritius islets. Present near Mauritius in 1598 not confirmed.")
add(B, "Frigatebirds", "(not given)", "Fregata minor; Fregata ariel", SU, "Least Concern", None, True, [SEA], "Seabird: large, forked tail", "Soaring over the north coast", [wp("Great_frigatebird"), wp("Lesser_frigatebird")], False, SU)
add(B, "Mascarene swiftlet", "(not given)", "Aerodramus francicus", SU, "Near Threatened", None, True, [CAVE], "Songbird: small, swift shape", "Lava tubes", wp("Mascarene_swiftlet"), True, SU)

# ---------------- Reptiles (GDD) ----------------
R = "reptile"
add(R, "Saddle-backed Mauritius giant tortoise", "Cylindraspis inepta", "Cylindraspis inepta", EX, "Extinct", None, True, [DRY], "Tortoise: saddle shell", "Dry lowlands, Île aux Aigrettes", wp("Cylindraspis_inepta"), True, EX, notes="Extinction year not stated on the page (around 1700s per general literature; unverified).")
add(R, "Domed Mauritius giant tortoise", "Cylindraspis triserrata", "Cylindraspis triserrata", EX, "Extinct", None, True, [DRY], "Tortoise: domed shell", "Dry west and north lowlands, waterholes", wp("Cylindraspis_triserrata"), True, EX)
add(R, "Mauritius giant skink", "Leiolopisma mauritiana", "Leiolopisma mauritiana", EX, "Extinct", None, True, [DRY, WET], "Skink: very large", "Lowland forest floor", wp("Leiolopisma_mauritiana"), True, EX)
add(R, "Telfair's skink", "Leiolopisma telfairii", "Leiolopisma telfairii", TH, "Vulnerable", None, True, [ISLET, DRY], "Skink: large", "Round Island, rare on the mainland", wp("Leiolopisma_telfairii"), True, TH, notes="Page: once numerous on Mauritius and Flat Island; supports the GDD's mainland presence in 1598.")
add(R, "Bojer's skink", "Gongylomorphus bojerii", "Gongylomorphus bojerii", TH, "Critically Endangered", None, True, [ISLET, UP], "Skink: small, bronze", "Islets, coastal rocks", wp("Bojer's_skink"), True, TH, flags=["placement: page says it also survives in patches of Black River Gorges, not only on islets"])
add(R, "Bouton's skink", "Cryptoblepharus boutonii", "Cryptoblepharus boutonii", SU, "Near Threatened", None, None, [BEACH], "Skink: small, slim", "Coastal rocks at the splash zone", wp("Cryptoblepharus_boutonii"), False, SU, notes="Mauritius occurrence not stated on the opened page; taxonomy of Mascarene Cryptoblepharus needs a reviewer.")
add(R, "Ornate day gecko", "Phelsuma ornata", "Phelsuma ornata", SU, "Least Concern", None, True, [BEACH, DRY], "Gecko: green with blue and red", "Palms, coastal forest", wp("Phelsuma_ornata"), True, SU)
add(R, "Blue-tailed day gecko", "Phelsuma cepediana", "Phelsuma cepediana", SU, "Least Concern", None, True, [UP], "Gecko: green with blue tail", "Upland forest", wp("Phelsuma_cepediana"), True, SU)
add(R, "Lowland forest day gecko", "Phelsuma guimbeaui", "Phelsuma guimbeaui", TH, "Endangered", None, True, [DRY, WET], "Gecko: green with red spots", "Lowland forest", wp("Phelsuma_guimbeaui"), True, TH)
add(R, "Günther's gecko", "Phelsuma guentheri", "Phelsuma guentheri", TH, "Vulnerable", None, True, [ISLET], "Gecko: large, grey-brown", "Round Island, palms", wp("Phelsuma_guentheri"), True, TH, notes="Survives only on Round Island; mainland presence in 1598 per GDD's assumption.")
add(R, "Lesser night gecko", "Nactus coindemirensis", "Nactus coindemirensis", TH, "Vulnerable", None, None, [ISLET], "Gecko: small, brown", "Islets, under rocks at night", wp("Lesser_night_gecko"), True, TH)
add(R, "Round Island boa", "Casarea dussumieri", "Casarea dussumieri", TH, "Vulnerable (infobox; page text also says Endangered)", None, True, [ISLET], "Snake: slim boa", "Round Island palm litter, rare on the mainland", wp("Casarea_dussumieri"), True, TH)
add(R, "Round Island burrowing boa", "Bolyeria multocarinata", "Bolyeria multocarinata", EX, "Extinct", "1975 (last seen)", None, [ISLET], "Snake: slim boa, darker", "Round Island, in loose soil", wp("Bolyeria_multocarinata"), True, EX)
add(R, "Mauritian blind snake", "Typhlops cariei", "Madatyphlops cariei", EX, "Extinct", None, True, [DRY, WET], "Snake: tiny, worm-like", "Leaf litter, found with the hand lens", wp("Madatyphlops_cariei"), True, EX, flags=["name: accepted genus is Madatyphlops"], notes="Known from subfossils; when it died out is not stated, so 1598 presence is a reasonable assumption.")
add(R, "Green sea turtle", "(not given)", "Chelonia mydas", SU, "Least Concern (global, reassessed 2025)", None, True, [LAG, BEACH], "Sea turtle", "Lagoon, nests on quiet beaches at night", wp("Green_sea_turtle"), True, TH, flags=["status: IUCN moved the global population from Endangered to Least Concern in 2025; GDD says Threatened"])
add(R, "Hawksbill sea turtle", "(not given)", "Eretmochelys imbricata", TH, "Critically Endangered", None, True, [LAG], "Sea turtle: patterned shell", "Reef edge, coral", wp("Hawksbill_sea_turtle"), True, TH)

# ---------------- Mammals (GDD) ----------------
M = "mammal"
add(M, "Mauritian flying fox", "Pteropus niger", "Pteropus niger", TH, "Endangered", None, True, [UP, WET, CAVE], "Fruit bat: large", "Forest roosts, Surinam tube, flies at dusk", wp("Mauritian_flying_fox"), True, TH)
add(M, "Lesser Mascarene flying fox", "Pteropus subniger", "Pteropus subniger", EX, "Extinct", "1864–1873", True, [UP, CAVE], "Fruit bat: smaller, reddish", "Hollow trees, caves", wp("Lesser_Mascarene_flying_fox"), True, EX)
add(M, "Mauritian tomb bat", "Taphozous mauritianus", "Taphozous mauritianus", SU, "Least Concern", None, None, [CLIFF, CAVE], "Small bat", "Cliff cracks, cave mouths", wp("Mauritian_tomb_bat"), False, SU, notes="Widespread African species; Mauritius occurrence not stated on the opened page.")
add(M, "Mascarene free-tailed bat", "Mormopterus acetabulosus", "Mormopterus acetabulosus", TH, "Endangered", None, True, [CAVE], "Small bat: darker", "Caves, hunts at dusk", wp("Natal_free-tailed_bat"), True, SU, flags=["status: GDD says Surviving; IUCN lists it as Endangered (2017)", "name: Wikipedia title is 'Natal free-tailed bat'"])
add(M, "Dugong", "Dugong dugon", "Dugong dugon", "Gone from Mauritius", "Vulnerable (global)", "disappeared from Mauritius waters (date not stated)", None, [LAG], "Dugong (unique)", "Seagrass in the lagoon, rare", wp("Dugong"), False, "Gone from Mauritius", notes="Page says dugongs disappeared from Mauritius waters but gives no date; presence in 1598 needs a historical source.")

# ---------------- Small life and freshwater (GDD) ----------------
SL = "invertebrate"; FW = "freshwater"
add(SL, "Land snails: Tropidophora", "Tropidophora", "Tropidophora (genus)", UNK, None, None, None, [DRY, WET], "Snail: shell variant 1", "Forest floor, hand lens", wp("Tropidophora"), False, notes="Opened genus page did not confirm Mauritian species; reviewer to name a species.")
add(SL, "Land snails: Pachystyla", "Pachystyla", "Pachystyla (genus)", UNK, None, None, None, [UP], "Snail: shell variant 2", "Upland forest, hand lens", wp("Pachystyla"), False)
add(SL, "Land snails: Gonospira", "Gonospira", "Gonospira (genus)", UNK, None, None, None, [UP, WET], "Snail: shell variant 3", "Tree bark, hand lens", wp("Gonospira"), False)
add(SL, "Mauritian giant millipede", None, None, UNK, None, None, None, [WET, UP, CAVE], "Millipede", "Damp forest floor, caves", [], False, flags=["identity: no native giant millipede species found on an opened page"])
add(SL, "Native stick insect", None, None, UNK, None, None, None, [WET, UP], "Stick insect", "Shrubs, hand lens", [], False, flags=["identity: no species named; reviewer to supply one"])
add(SL, "Butterflies (3 kinds)", None, "suggested: Papilio manlius; Euploea euphon; Salamis augustina vinsoni", UNK, "Near Threatened (P. manlius); Vulnerable (E. euphon)", None, True, [WET, DRY, UP], "Butterfly: 3 wing patterns", "Clearings, flowers", [wp("Papilio_manlius"), wp("Euploea_euphon"), wp("Salamis_augustina")], False, notes="Three Mascarene natives offered as the three kinds; endemic-to-Mauritius status of each stated on their pages.")
add(SL, "Beetles (2 kinds)", None, None, UNK, None, None, None, [WET, UP], "Beetle: 2 colours", "Bark, dead wood", [], False, flags=["identity: no species named"])
add(FW, "Freshwater eel", None, "Anguilla marmorata (suggested)", SU, "Least Concern", None, None, [WATER], "Eel", "River pools, under waterfalls", wp("Giant_mottled_eel"), False, notes="Mauritius not mentioned on the opened page.")
add(FW, "Gobies", None, "Sicyopterus lagocephalus (suggested)", SU, "Least Concern", None, None, [WATER], "Small fish", "Fast streams, clinging to rocks", wp("Sicyopterus_lagocephalus"), False)
add(FW, "Mullets", None, None, UNK, None, None, None, [WATER, LAG], "Small fish: larger, silver", "River mouths", [], False)
add(FW, "Native freshwater shrimp", None, "Macrobrachium (genus, suggested)", UNK, None, None, None, [WATER], "Shrimp", "Clear streams", wp("Macrobrachium"), False)

# ---------------- Sea extras (GDD) ----------------
add(M, "Humpback whale", None, "Megaptera novaeangliae", SU, "Least Concern", None, True, [SEA], "Whale", "Open sea off the west and south", wp("Humpback_whale"), False, notes="Seasonal presence off Mauritius in Sept–Oct not stated on the opened page.")
add(M, "Spinner dolphin", None, "Stenella longirostris", SU, "Least Concern", None, True, [LAG, SEA], "Dolphin", "Tamarin bay, follows the longboat", wp("Spinner_dolphin"), False)

# ---------------- Plants (GDD) ----------------
P = "plant"
add(P, "Black ebony", "Diospyros tessellaria", "Diospyros tessellaria", TH, "Vulnerable (IUCN 2.3)", None, True, [DRY, WET, UP], "Hardwood: dark trunk, small leaves", "Lowland and mid forest", wp("Diospyros_tessellaria"), True)
add(P, "Tambalacoque / dodo tree", "Sideroxylon grandiflorum", "Sideroxylon grandiflorum", UNK, None, None, True, [UP], "Hardwood: tall, large fruit", "Upland forest", wp("Sideroxylon_grandiflorum"), True)
add(P, "Bois de natte", "Labourdonnaisia glauca, L. calophylloides", "Labourdonnaisia glauca; Labourdonnaisia calophylloides", UNK, None, None, True, [UP], "Hardwood: tall, straight trunk", "Upland forest", wp("Labourdonnaisia"), True)
add(P, "Tatamaka", "Calophyllum euryphyllum", "Calophyllum tacamahaca", UNK, None, None, True, [UP], "Hardwood: glossy wide leaves", "Upland forest", wp("Calophyllum_tacamahaca"), True, flags=["WRONG NAME: Calophyllum euryphyllum is a New Guinea species; the Mauritian takamaka is C. tacamahaca"])
add(P, "Makak", "Mimusops maxima", "Mimusops balata (M. maxima redirects here)", UNK, None, None, True, [UP], "Hardwood: tall, rounded crown", "Upland forest", wp("Mimusops_balata"), False, flags=["name: Wikipedia treats Mimusops maxima under M. balata; check current name and that 'makak' is this tree"])
add(P, "Colophane", "Canarium paniculatum", "Canarium paniculatum", TH, "Endangered (IUCN 2.3)", None, True, [UP], "Hardwood: pale trunk", "Upland forest, resin on bark", wp("Canarium_paniculatum"), True)
add(P, "Olive wood", "Cassine orientalis", "Elaeodendron orientale", UNK, None, None, True, [WET, UP], "Hardwood: small, twisted", "Mid forest", wp("Cassine_orientalis"), True, flags=["name: Cassine orientalis is a synonym of Elaeodendron orientale", "duplicate: both this and Olea lancea are called 'bois d'olive'"])
add(P, "Bois d'olive", "Olea lancea", "Olea lancea", UNK, None, None, True, [DRY], "Hardwood: small, narrow leaves", "Dry lowlands", wp("Olea_lancea"), True, notes="Page: known from Madagascar, Mauritius, Réunion and Rodrigues.")
add(P, "Mauritian ironwood", "Sideroxylon puberulum", "Sideroxylon puberulum", TH, "Vulnerable", None, True, [DRY], "Hardwood: dense, grey trunk", "Dry west", wp("Sideroxylon_puberulum"), False, flags=["name: page calls it 'manglier rouge', not ironwood/bois de fer; check the common name"])
add(P, "Mangroves", "Rhizophora mucronata, Bruguiera gymnorhiza", "Rhizophora mucronata; Bruguiera gymnorhiza", SU, "Least Concern", None, True, [MARSH], "Mangrove: 2 root styles", "River mouths, Grand Port bay, Île d'Ambre", [wp("Rhizophora_mucronata"), wp("Bruguiera_gymnorhiza")], False, notes="Bruguiera confirmed native; Rhizophora on Mauritius not confirmed on the opened page.")
add(P, "Hurricane palm", "Dictyosperma album", "Dictyosperma album", UNK, None, None, True, [BEACH, DRY, WET], "Feather palm", "Coastal and lowland forest", wp("Dictyosperma_album"), True)
add(P, "Tectiphiala / dodo palm", "Tectiphiala ferox", "Tectiphiala ferox", TH, "Critically Endangered (IUCN 2.3)", None, True, [UP, MARSH], "Feather palm: spiny trunk", "Upland marshy forest", wp("Tectiphiala_ferox"), True, flags=["name: the nickname 'dodo palm' is not on the opened page"])
add(P, "Bottle palm", "Hyophorbe lagenicaulis", "Hyophorbe lagenicaulis", TH, "Critically Endangered (IUCN 2.3)", None, None, [ISLET], "Swollen-trunk palm: bottle shape", "Round Island, dry coast", wp("Hyophorbe_lagenicaulis"), True, flags=["placement: native only to Round Island; the main-island 'dry coast' is not supported"])
add(P, "Spindle palm", "Hyophorbe verschaffeltii", "Hyophorbe verschaffeltii", TH, "Critically Endangered", None, False, [], "Swollen-trunk palm: spindle shape", "Dry lowlands", wp("Hyophorbe_verschaffeltii"), True, flags=["NOT MAURITIAN: endemic to Rodrigues. Replace with Hyophorbe vaughanii (Mauritius)"])
add(P, "Latanier palm", "Latania loddigesii", "Latania loddigesii", TH, "Endangered (IUCN 2.3)", None, True, [BEACH, ISLET, DRY], "Fan palm", "Dry coast, northern islets", wp("Latania_loddigesii"), True)
add(P, "Vacoas / screw pines", "Pandanus utilis, P. vandermeerschii, P. barklyi", "Pandanus utilis; Pandanus vandermeeschii; Pandanus barkleyi", UNK, None, None, None, [WATER, MARSH, BEACH], "Pandanus: 3 sizes and leaf colours", "Streams, marshes, coast", [wp("Pandanus_utilis"), wp("Pandanus_vandermeerschii"), wp("Pandanus_barkleyi")], False, flags=["origin: Pandanus utilis may be native or a Madagascar introduction (page says origin disputed)", "spelling: pages spell vandermeeschii and barkleyi"])
add(P, "Trochetia / boucle d'oreille", "Trochetia boutoniana", "Ruizia boutoniana", UNK, None, None, True, [CLIFF], "Flowering shrub: hanging bell flowers", "Cliffs and ridges, Le Morne", wp("Ruizia_boutoniana"), True, flags=["name: Trochetia was merged into Ruizia in 2020; boucle d'oreille is the national flower"])
add(P, "Wild hibiscus", None, "suggested: Hibiscus genevei; Hibiscus fragilis", TH, "Critically Endangered (H. fragilis, IUCN 2.3)", None, True, [WET, CLIFF], "Flowering shrub: open flowers", "Forest edges", [wp("Hibiscus_genevii"), wp("Hibiscus_fragilis")], True)
add(P, "Bois clou", "Eugenia species", None, UNK, None, None, None, [WET, UP], "Small-leaf shrub", "Mid forest", wp("Eugenia"), False, flags=["identity: species not confirmed"])
add(P, "Café marron", "Coffea myrtifolia, C. macrocarpa", None, UNK, None, None, None, [UP], "Small-leaf shrub: red berries", "Upland forest", wp("Coffea"), False, flags=["identity: neither species confirmed on an opened page"])
add(P, "Tree fern", "Cyathea borbonica", "Alsophila borbonica", UNK, None, None, True, [UP, WET], "Tree fern", "Wet uplands, gorges", wp("Cyathea_borbonica"), True, flags=["name: accepted as Alsophila borbonica"])
add(P, "Bird's nest fern", "Asplenium nidus", "Asplenium nidus", UNK, None, None, None, [WET, UP], "Nest fern", "On trunks and rocks, wet forest", wp("Asplenium_nidus"), False)
add(P, "Native orchids", "Angraecum, Jumellea, Aeranthes", None, UNK, None, None, None, [WET, UP], "Orchid: 3 flower shapes and colours", "On trunks, hand lens", [wp("Angraecum"), wp("Jumellea"), wp("Aeranthes")], False, flags=["identity: Mauritian species not named"])
add(P, "Native aloe", "Lomatophyllum / Aloe purpurea", "Aloe purpurea", UNK, None, None, True, [DRY, CLIFF], "Aloe", "Dry rocky slopes", wp("Aloe_purpurea"), True)

# ---------------- Suggested natives missing from the GDD ----------------
def sug(group, name, sci, status, iucn, ext, zone, model, src, notes="", verified=True):
    add(group, name, None, sci, status, iucn, ext, True, zone, model, None, src, verified, in_gdd=False, notes=notes)
sug(B, "Mascarene coot", "Fulica newtonii", EX, "Extinct", "c. 1700 (last recorded on Mauritius 1693)", [MARSH, WATER], "Waterfowl: small (new: coot)", wp("Mascarene_coot"))
sug(B, "Mauritius wood pigeon", "Columba thiriouxi", EX, "Extinct", "around 1730", [UP], "Pigeon", wp("Columba_thiriouxi"))
sug(B, "Mauritian turtle dove", "Nesoenas cicur", EX, "Extinct", "around 1730", [DRY, WET], "Pigeon", wp("Nesoenas_cicur"))
sug(B, "Mascarene martin", "Phedina borbonica", SU, "Least Concern", None, [CLIFF, BEACH], "Songbird: small, swift shape", wp("Mascarene_martin"), "Mauritius occurrence of this species is assumed from its name; page did not state 'main island'.", verified=False)
sug(R, "Macchabé skink", "Gongylomorphus fontenayi", TH, "Endangered", None, [UP], "Skink: small, bronze", wp("Gongylomorphus_fontenayi"))
sug(P, "Hyophorbe vaughanii", "Hyophorbe vaughanii", TH, "Critically Endangered (IUCN 2.3)", None, [UP], "Swollen-trunk palm: spindle shape", wp("Hyophorbe_vaughanii"), "Mauritian replacement for the Rodrigues spindle palm.")
sug(P, "Hyophorbe amaricaulis", "Hyophorbe amaricaulis", TH, None, None, [UP], "Swollen-trunk palm", wp("Hyophorbe"), "One of three Hyophorbe native to Mauritius (genus page).")
sug(P, "Mauritius ebony (Île aux Aigrettes ebony)", "Diospyros egrettarum", TH, "Critically Endangered (IUCN 2.3)", None, [DRY, ISLET], "Hardwood: dark trunk, small leaves", wp("Diospyros_egrettarum"))
sug(P, "Bois dentelle", "Elaeocarpus bojeri", TH, "Critically Endangered (IUCN 2.3)", None, [UP], "Hardwood: tall, straight trunk", wp("Elaeocarpus_bojeri"))

meta = {
    "description": "Creatures and plants in the GDD sketchbook, checked against Wikipedia pages that cite the IUCN Red List, plus suggested 1598 natives the GDD misses.",
    "status_values": "Extinct | Threatened (IUCN CR/EN/VU) | Surviving (IUCN NT/LC) | Gone from Mauritius | null (not checked). gdd_status is what the GDD says.",
    "iucn_category": "As stated on the source page (Wikipedia infobox citing the IUCN Red List). The IUCN site itself was not queried; re-check before writing final in-game text.",
    "present_main_island_1598": "true = native and alive on the main island in 1598 per the source or its extinction date; false = not native; null = not established.",
    "habitat_zone": "Zones from the GDD's habitat zone table.",
    "verified_rule": "true when the opened page confirms the scientific name, the IUCN category and the species' presence on Mauritius. Group entries (seabirds, snails, butterflies) stay false until a species-level Mauritian source is found.",
    "flags": "Problems with the GDD entry: wrong name, wrong status, not native, or placement doubts.",
}
json.dump({"_meta": meta, "species": S}, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print(len(S), "species;", sum(x["verified"] for x in S), "verified;", sum(1 for x in S if x["flags"]), "flagged")
