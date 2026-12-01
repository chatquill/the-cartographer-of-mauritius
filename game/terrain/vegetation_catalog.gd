class_name VegetationCatalog
extends RefCounted
## The forest's species and the rules that place them. Shared by the terrain scene builder
## (Terrain3D mesh assets) and the vegetation bake (where instances go). Placement is
## driven only by data: the ground texture painted by tools/terrain/control.py, height and
## slope. Nothing is hand-placed, so the same rules work for the whole island.
##
## Models are CC0 (Poly Haven) or our own procedural ones. Each stands in for a native
## 1598 plant from data/species.json; the stand-ins are listed in tools/assets/README.md.

## Ground types, read from the Terrain3D control map (base texture id, see control.py).
enum Ground { FOREST, OPEN, SHORE, ROCK, WET, NONE }

## Terrain texture ids (tools/terrain/config.py TEXTURES).
const TEX_SAND := 0
const TEX_GRASS := 1
const TEX_FOREST_FLOOR := 2
const TEX_ROCK := 3
const TEX_MUD := 4
const TEX_RIVER_STONES := 5
const TEX_LEAF_LITTER := 6
const TEX_LATERITE := 7

## Height of the canopy model (jacaranda) at scale 1, metres.
const MODEL_HEIGHT := 18.0

## Layers are placed in separate passes: grid spacing and chance per ground type.
const LAYERS := {
	"tree": {
		"spacing": 9.0,
		"density": {Ground.FOREST: 0.9, Ground.WET: 0.75, Ground.OPEN: 0.1, Ground.SHORE: 0.3, Ground.ROCK: 0.05, Ground.NONE: 0.0},
	},
	"shrub": {
		"spacing": 6.0,
		"density": {Ground.FOREST: 0.25, Ground.WET: 0.25, Ground.OPEN: 0.1, Ground.SHORE: 0.04, Ground.ROCK: 0.04, Ground.NONE: 0.0},
	},
}

## Rare giant trees with a walk-in hollow under the roots (game/world/hero_tree.gd).
## One chance per cell of `grid` metres; only on flat forest ground.
const HERO := {"grid": 450.0, "chance": 0.2, "max_slope": 10.0, "height": Vector2(8.0, 350.0), "clear_radius": 10.0}

## weights: relative chance per ground type. height: allowed band (m). Heights of the models
## at scale 1: jacaranda ~18 m, tree_small ~4.4 m, island trees ~4.7 m, palm ~14 m,
## pandanus ~6.5 m, tree fern ~5.5 m, pachira ~1.9 m.
## lods: Terrain3D LOD far distances. shadow_impostor: LOD whose mesh draws the shadows of
## the nearer LODs (tree shadows were the biggest frame cost).
const SPECIES := [
	{
		"name": "canopy_tambalacoque", "native": "tambalacoque / bois de natte / makak (Sapotaceae canopy)",
		"scene": "res://assets/plants/jacaranda/jacaranda.gltf", "layer": "tree",
		"weights": {Ground.FOREST: 0.12, Ground.WET: 0.08, Ground.OPEN: 0.05},
		"scale": Vector2(0.85, 1.35), "height": Vector2(3.0, 520.0), "max_slope": 30.0,
		"lods": [18.0, 55.0, 200.0, 1600.0], "shadow_impostor": 2,
	},
	{
		"name": "canopy_tambalacoque_jungle", "native": "same, with buttress roots and lianas",
		"scene": "res://assets/plants/jacaranda_jungle/jacaranda_jungle.gltf", "layer": "tree",
		"weights": {Ground.FOREST: 0.1, Ground.WET: 0.06},
		"scale": Vector2(0.9, 1.35), "height": Vector2(3.0, 450.0), "max_slope": 25.0,
		"lods": [18.0, 55.0, 200.0, 1600.0], "shadow_impostor": 2,
	},
	{
		"name": "ebony", "native": "black ebony (Diospyros tessellaria), slender dark-trunked mid layer",
		"scene": "res://assets/plants/tree_small/tree_small.gltf", "layer": "tree",
		"weights": {Ground.FOREST: 0.3, Ground.WET: 0.2, Ground.OPEN: 0.25, Ground.ROCK: 0.4},
		"scale": Vector2(1.6, 2.8), "height": Vector2(2.0, 700.0), "max_slope": 38.0,
		"lods": [12.0, 40.0, 140.0, 1200.0], "shadow_impostor": 2,
	},
	{
		"name": "takamaka_a", "native": "takamaka (Calophyllum), gnarled, coast and dry ground",
		"scene": "res://assets/plants/island_tree_01/island_tree_01.gltf", "layer": "tree",
		"weights": {Ground.FOREST: 0.08, Ground.OPEN: 0.22, Ground.SHORE: 0.18, Ground.ROCK: 0.3},
		"scale": Vector2(1.5, 2.5), "height": Vector2(1.5, 700.0), "max_slope": 40.0,
		"lods": [12.0, 40.0, 140.0, 1200.0], "shadow_impostor": 2,
	},
	{
		"name": "takamaka_b", "native": "takamaka / bois d'olive, low windswept form",
		"scene": "res://assets/plants/island_tree_02/island_tree_02.gltf", "layer": "tree",
		"weights": {Ground.FOREST: 0.08, Ground.OPEN: 0.22, Ground.SHORE: 0.14, Ground.ROCK: 0.3},
		"scale": Vector2(1.5, 2.5), "height": Vector2(1.5, 700.0), "max_slope": 40.0,
		"lods": [12.0, 40.0, 140.0, 1200.0], "shadow_impostor": 2,
	},
	{
		"name": "palm_latanier", "native": "latanier / hurricane palm (Latania, Dictyosperma)",
		"scene": "res://assets/plants/palm/palm.gltf", "layer": "tree",
		"weights": {Ground.SHORE: 0.6, Ground.OPEN: 0.06, Ground.FOREST: 0.03},
		"scale": Vector2(0.8, 1.25), "height": Vector2(0.6, 40.0), "max_slope": 25.0,
		"lods": [30.0, 90.0, 300.0, 1600.0], "shadow_impostor": 0,
	},
	{
		"name": "vacoas_pandanus", "native": "vacoas (Pandanus), streams, marsh and coast",
		"scene": "res://assets/plants/pandanus/pandanus.gltf", "layer": "tree",
		"weights": {Ground.WET: 0.45, Ground.SHORE: 0.35, Ground.OPEN: 0.05, Ground.FOREST: 0.03},
		"scale": Vector2(0.8, 1.3), "height": Vector2(0.4, 500.0), "max_slope": 25.0,
		"lods": [25.0, 70.0, 250.0, 1200.0], "shadow_impostor": 0,
	},
	{
		"name": "tree_fern", "native": "tree fern (Cyathea), wet uplands and gorges",
		"scene": "res://assets/plants/tree_fern/tree_fern.gltf", "layer": "tree",
		"weights": {Ground.FOREST: 0.22, Ground.WET: 0.35, Ground.OPEN: 0.08},
		"scale": Vector2(0.8, 1.4), "height": Vector2(250.0, 900.0), "max_slope": 38.0,
		"lods": [25.0, 70.0, 250.0, 900.0], "shadow_impostor": 0,
	},
	{
		"name": "understorey_shrub", "native": "understorey shrubs (bois de chandelle, café marron)",
		"scene": "res://assets/plants/pachira/pachira.gltf", "layer": "shrub",
		"weights": {Ground.FOREST: 1.0, Ground.WET: 1.0, Ground.OPEN: 1.0, Ground.ROCK: 0.5, Ground.SHORE: 0.3},
		"scale": Vector2(0.9, 1.5), "height": Vector2(0.8, 700.0), "max_slope": 35.0,
		"lods": [8.0, 25.0, 70.0], "shadow_impostor": 0, "shadows": false,
	},
	# Rocks and forest debris: placed by their own rules in the bake (ROCKS below), with
	# collision for the big ones (game/world/prop_colliders.gd). Weights are unused.
	{"name": "boulder_a", "scene": "res://assets/plants/boulder_a/boulder_a.gltf", "layer": "rock", "weights": {},
		"scale": Vector2(1, 1), "height": Vector2(-10, 1000), "max_slope": 90.0, "lods": [40.0, 160.0, 900.0], "shadow_impostor": 0},
	{"name": "boulder_b", "scene": "res://assets/plants/boulder_b/boulder_b.gltf", "layer": "rock", "weights": {},
		"scale": Vector2(1, 1), "height": Vector2(-10, 1000), "max_slope": 90.0, "lods": [40.0, 160.0, 900.0], "shadow_impostor": 0},
	{"name": "boulder_c", "scene": "res://assets/plants/boulder_c/boulder_c.gltf", "layer": "rock", "weights": {},
		"scale": Vector2(1, 1), "height": Vector2(-10, 1000), "max_slope": 90.0, "lods": [40.0, 160.0, 900.0], "shadow_impostor": 0},
	{"name": "log", "scene": "res://assets/plants/log/log.gltf", "layer": "debris", "weights": {},
		"scale": Vector2(1, 1), "height": Vector2(-10, 1000), "max_slope": 90.0, "lods": [20.0, 60.0, 200.0], "shadow_impostor": 0, "shadows": false},
	{"name": "stump", "scene": "res://assets/plants/stump/stump.gltf", "layer": "debris", "weights": {},
		"scale": Vector2(1, 1), "height": Vector2(-10, 1000), "max_slope": 90.0, "lods": [20.0, 60.0, 200.0], "shadow_impostor": 0, "shadows": false},
]

## Rock placement (the bake's rock pass), by terrain situation. size: scale range for the
## boulder models (~1.5 m across at scale 1); share: chance per ROCK_SPACING cell.
## Situations: scree under steep faces, ridge/summit outcrops, moderate slopes, riverbeds,
## shore, forest floor clutter. Big rocks get collision (COLLIDE_ABOVE metres tall).
const ROCK_SPACING := 5.0
## Small stones, rock clusters and dry branches are not here: the runtime Litter layer
## (game/world/undergrowth_scatter.gd) scatters them near the player.
const ROCKS := {
	"scree": {"share": 0.4, "size": Vector2(0.6, 2.4)},
	"outcrop": {"share": 0.2, "size": Vector2(2.0, 5.5)},
	"slope": {"share": 0.012, "size": Vector2(0.8, 2.2)},
	"river": {"share": 0.12, "size": Vector2(0.6, 1.6)},
	"shore": {"share": 0.03, "size": Vector2(0.6, 1.8)},
}
## Forest debris: logs, stumps and dry branches under forest, one chance per cell.
const DEBRIS_SPACING := 11.0
const DEBRIS_SHARE := 0.12
const COLLIDE_ABOVE := 0.55
## Mixes change from place to place: every tree species has its own noise field (this many
## metres across) multiplying its weight.
const PATCH_SIZE := 420.0


static func ground_of(base_id: int, height: float) -> Ground:
	if height < 0.3:
		return Ground.NONE
	match base_id:
		TEX_LEAF_LITTER, TEX_FOREST_FLOOR:
			return Ground.FOREST
		TEX_LATERITE:
			return Ground.OPEN
		TEX_GRASS:
			return Ground.OPEN
		TEX_SAND:
			return Ground.SHORE
		TEX_ROCK:
			return Ground.ROCK
		TEX_MUD, TEX_RIVER_STONES:
			return Ground.WET
		_:
			return Ground.NONE


static func species_index(species_name: String) -> int:
	for i in SPECIES.size():
		if SPECIES[i]["name"] == species_name:
			return i
	return -1


## Picks a species of `layer` for this ground, height and slope (roll in 0..1), or -1.
static func pick_species(ground: Ground, height: float, slope_deg: float, roll: float, layer := "tree", mult := PackedFloat32Array()) -> int:
	var total := 0.0
	var allowed: Array[int] = []
	for i in SPECIES.size():
		var s: Dictionary = SPECIES[i]
		if s["layer"] != layer:
			continue
		if height < s["height"].x or height > s["height"].y or slope_deg > s["max_slope"]:
			continue
		var w: float = s["weights"].get(ground, 0.0) * (mult[i] if i < mult.size() else 1.0)
		if w > 0.0:
			allowed.append(i)
			total += w
	if allowed.is_empty():
		return -1
	var x := roll * total
	for i in allowed:
		x -= SPECIES[i]["weights"][ground] * (mult[i] if i < mult.size() else 1.0)
		if x <= 0.0:
			return i
	return allowed[-1]


static func hero_allowed(ground: Ground, height: float, slope_deg: float) -> bool:
	var h: Vector2 = HERO["height"]
	return ground == Ground.FOREST and slope_deg <= HERO["max_slope"] and height >= h.x and height <= h.y


static func mesh_asset(index: int) -> Terrain3DMeshAsset:
	var s: Dictionary = SPECIES[index]
	var ma := Terrain3DMeshAsset.new()
	ma.name = s["name"]
	ma.id = index
	ma.scene_file = load(s["scene"])
	var lods: Array = s["lods"]
	for lod in lods.size():
		ma.set_lod_range(lod, lods[lod])
	ma.last_lod = lods.size() - 1
	ma.last_shadow_lod = mini(1 if s["layer"] == "rock" else 2, lods.size() - 1)
	ma.shadow_impostor = s["shadow_impostor"]
	ma.fade_margin = 6.0
	if not s.get("shadows", true):
		ma.cast_shadows = RenderingServer.SHADOW_CASTING_SETTING_OFF
	return ma
