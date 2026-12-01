# Asset credits

All third-party assets here are CC0 (public domain) from [Poly Haven](https://polyhaven.com/license). No attribution is required; we credit them anyway.

| Asset | Used as | Source |
| --- | --- | --- |
| Island Tree 01 | Forest tree (Terrain3D instancer) | https://polyhaven.com/a/island_tree_01 |
| Island Tree 02 | Forest tree (Terrain3D instancer) | https://polyhaven.com/a/island_tree_02 |
| Fern 02 | Undergrowth | https://polyhaven.com/a/fern_02 |
| Calathea Orbifolia 01 | Undergrowth | https://polyhaven.com/a/calathea_orbifolia_01 |
| Anthurium Botany 01 | Undergrowth | https://polyhaven.com/a/anthurium_botany_01 |
| Jacaranda Tree | Canopy tree (tambalacoque stand-in), also the hero tree canopy | https://polyhaven.com/a/jacaranda_tree |
| Tree Small 02 | Mid-layer tree (ebony stand-in) | https://polyhaven.com/a/tree_small_02 |
| Pachira Aquatica 01 | Understorey shrubs | https://polyhaven.com/a/pachira_aquatica_01 |
| Bark Brown 02 | Bark of the palm, pandanus, tree fern, hero roots, lianas | https://polyhaven.com/a/bark_brown_02 |
| Forest Leaves 02 | Leaf-litter ground texture | https://polyhaven.com/a/forest_leaves_02 |
| Rustig Koppie Pure Sky | Sky (HDRI) | https://polyhaven.com/a/rustig_koppie_puresky |

Our own (made by our scripts, no third-party content): the palm, pandanus, tree fern, hero-tree roots, buttress roots and lianas (`tools/assets/build_*.py`), grass (`game/world/grass/build_grass.gd`) and the grass rustle sound (generated in `game/world/grass_rustle.gd`).

Terrain textures are listed in `game/terrain/textures/credits.json`.

## How the plant files are made

1. `python tools/assets/download.py` downloads the originals into `tools/assets/raw/` (not in git).
2. `"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P tools/assets/build_lods.py` writes `game/assets/plants/<name>/` with LOD0–LOD3 meshes. Trees keep a share of whole leaves at each LOD and scale them up, so canopies stay full at a fraction of the triangles.
3. `godot --headless --path game -s res://terrain/tools/bake_vegetation.gd` places the trees on the Grand Port terrain and saves them into the region data.
