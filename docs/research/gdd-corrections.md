# Proposed GDD corrections

From the data and research pass of 2026-12-01. The GDD is not edited here; whoever owns it can apply these. Each item links to the data record or page that supports it. "Must fix" means a source contradicts the GDD; "Should fix" means a better or more current fact; "Check" means unresolved.

## Must fix

| # | GDD section | GDD says | Should say | Source |
| --- | --- | --- | --- | --- |
| 1 | Plants: palms | Spindle palm (*Hyophorbe verschaffeltii*), dry lowlands | Not a Mauritian plant: it is endemic to Rodrigues. Use *Hyophorbe vaughanii* (one wild population, Mauritius) or *H. amaricaulis* | [H. verschaffeltii](https://en.wikipedia.org/wiki/Hyophorbe_verschaffeltii), [H. vaughanii](https://en.wikipedia.org/wiki/Hyophorbe_vaughanii) |
| 2 | Plants: hardwoods | Tatamaka (*Calophyllum euryphyllum*) | *Calophyllum tacamahaca* (takamaka). *C. euryphyllum* is from New Guinea | [C. tacamahaca](https://en.wikipedia.org/wiki/Calophyllum_tacamahaca) |
| 3 | Mammals | Mascarene free-tailed bat: Surviving | Threatened (IUCN Endangered, 2017) | [Natal free-tailed bat](https://en.wikipedia.org/wiki/Natal_free-tailed_bat) |
| 4 | Birds | Mascarene paradise flycatcher: Threatened | Surviving (IUCN Least Concern for the species; the Mauritius subspecies is *T. b. desolata*) | [page](https://en.wikipedia.org/wiki/Mascarene_paradise_flycatcher) |
| 5 | Reptiles | Green sea turtle: Threatened | Surviving (IUCN reclassified the global population to Least Concern in 2025) | [Green sea turtle](https://en.wikipedia.org/wiki/Green_sea_turtle) |
| 6 | Birds | Mauritius owl (*Mascarenotus sauzieri*) | *Otus sauzieri* (genus changed after a 2018 DNA study) | [Mauritius owl](https://en.wikipedia.org/wiki/Mauritius_owl) |
| 7 | Reptiles | Mauritian blind snake (*Typhlops cariei*) | *Madatyphlops cariei* | [page](https://en.wikipedia.org/wiki/Madatyphlops_cariei) |
| 8 | Reptiles heading | "17 entries" | The table has 16 rows | GDD itself |
| 9 | Mountains table | Le Pouce 812 m (fine), Lion Mountain / Trois Mamelles / Rempart "check height" | Trois Mamelles 629 m (French Wikipedia and OSM agree). Lion Mountain 490 m and Rempart 600 m come from OSM only | `data/peaks.json` |
| 10 | History | Named after "Prince Maurice of Nassau" | "Maurice of Nassau, the stadtholder" (he became Prince of Orange only in 1618) | [Maurice, Prince of Orange](https://en.wikipedia.org/wiki/Maurice,_Prince_of_Orange) |

## Should fix

| # | GDD section | Change | Source |
| --- | --- | --- | --- |
| 11 | Mountains | Corps de Garde: Wikipedia 720 m, OSM 740 m. Keep "about 720–740 m" until the DEM settles it | `data/peaks.json` |
| 12 | Mountains | Add missing peaks. Biggest gaps: Piton Savanne (715 m, OSM), Mount Bambou (631 m), Les Deux Mamelles, Calebasses, Junction Peak, Mount Lagrave, Brise Fer, Signal Mountain, Montagne Longue, Mont Saint-Pierre, Montagne des Créoles, Mont Camizard. 61 named peaks in total | `data/peaks.json` |
| 13 | Undoing the modern landscape | Add the reservoirs the GDD misses: Piton du Milieu, Bagatelle Dam, Valetta, Eau Bleue reservoir and La Nicolière. The GDD's five are confirmed as reservoirs in OSM | `data/landmarks.json` (kind `reservoir`) |
| 14 | Waterfalls | Rochester Falls is about 10 m high on the Savanne River (Wikipedia). The "widest fall" and Chamarel "highest on the island" claims are unsourced. Chamarel is 95 m (100 m also quoted) | [Rochester Falls](https://en.wikipedia.org/wiki/Rochester_Falls), [Chamarel](https://en.wikipedia.org/wiki/Chamarel) |
| 15 | Trou aux Cerfs | Wikipedia gives 605 m high, 300–350 m across, about 80 m deep; the GDD's "80–100 m" upper figure is unsourced | [Trou aux Cerfs](https://en.wikipedia.org/wiki/Trou_aux_Cerfs) |
| 16 | Islets | "Île aux Phares" is not an OSM name. The lighthouse islet is Île aux Fouquets | `data/landmarks.json` |
| 17 | Bottle palm | "Round Island, dry coast": native only to Round Island. Drop "dry coast" or mark it a guess | [H. lagenicaulis](https://en.wikipedia.org/wiki/Hyophorbe_lagenicaulis) |
| 18 | Bojer's skink | "Islets, coastal rocks": it also survives in Black River Gorges patches | [Bojer's skink](https://en.wikipedia.org/wiki/Bojer%27s_skink) |
| 19 | Sheldgoose | Placed at Mare aux Vacoas; accounts say it kept mostly to the north of the island | [Mauritius sheldgoose](https://en.wikipedia.org/wiki/Mauritius_sheldgoose) |
| 20 | Plant names | Trochetia is now *Ruizia boutoniana* (2020); *Cassine orientalis* = *Elaeodendron orientale*; *Cyathea borbonica* = *Alsophila borbonica*; *Mimusops maxima* is treated under *M. balata*; *Sideroxylon puberulum* is "manglier rouge", not "ironwood" | `data/species.json` flags |
| 21 | Plant names | Two entries are both "bois d'olive" (*Elaeodendron orientale* and *Olea lancea*); give them distinct names | `data/species.json` |
| 22 | Pink pigeon, Echo parakeet | IUCN status is Vulnerable for both; "Threatened" still fits, but in-game text should not say "Endangered" | species pages |
| 23 | Arrival date | "anchored on 20 September": Huygens gives provisions from 19 September. Use "arrived 17–20 September" | `docs/research/history-check.md` |
| 24 | Dodo end | "gone within about 70 years": last accepted sighting 1662, so about 65 | [Dodo](https://en.wikipedia.org/wiki/Dodo) |
| 25 | Caves | A real lava tube, Caverne de Vacoas, is mapped in OSM on the plateau and could replace the invented "Plateau tube". OSM also maps Trois Cavernes (west) and La Cave Madame (northeast) | `data/landmarks.json` |

## Suggested additions (1598 natives the GDD misses)

Mascarene coot (*Fulica newtonii*, extinct c. 1700), Mauritius wood pigeon (*Columba thiriouxi*, extinct c. 1730), Mauritian turtle dove (*Nesoenas cicur*, extinct c. 1730), Mascarene martin (*Phedina borbonica*), Macchabé skink (*Gongylomorphus fontenayi*), *Hyophorbe vaughanii*, *Diospyros egrettarum*, *Elaeocarpus bojeri*, and named butterflies (*Papilio manlius*, *Euploea euphon*). All are in `data/species.json` with `in_gdd: false`.

## Check (unresolved, in the review pack)

- *Pandanus utilis*: native to the Mascarenes or brought from Madagascar? The page says the origin is disputed.
- Spellings *Pandanus vandermeerschii* / *barklyi* (GDD) vs *vandermeeschii* / *barkleyi* (Wikipedia).
- The GDD's "Mauritian giant millipede", "native stick insect", beetles, mullets and bois clou name no species.
- Dugong in Mauritius in 1598: a source says it disappeared from Mauritius waters but gives no date.
- What Mare aux Vacoas was before the dam: marsh, pond or a dry valley?
