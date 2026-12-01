extends SceneTree
## Places trees, shrubs, rocks and forest debris on a terrain scene with the Terrain3D
## instancer and saves them into the region data. Species and rules:
## res://terrain/vegetation_catalog.gd. Placement reads the ground painted by
## tools/terrain/control.py (forest litter, grass, sand, rock, mud), height and slope, so it
## works for any terrain extent (whole island included). Nothing is hand-placed.
##
##   godot --headless --path game -s res://terrain/tools/bake_vegetation.gd [-- --scene=res://terrain/grand_port.tscn]
##
## Also writes, next to the scene:
##   <scene>_hero_trees.json  rare giant trees (game/world/hero_trees.gd streams them)
##   <scene>_colliders.bin    big rocks, logs and stumps for collision near the player
##                            (game/world/prop_colliders.gd): float32 records of
##                            [asset id, basis x3 columns (9), origin (3)]
##
## Clearings: around camps and survey points listed in CLEARINGS (world x, z, radius).
## Re-run after the terrain or the catalogue changes. Does not touch the assets .tres
## (headless Terrain3D drops its texture list on save); the scene builder writes that.

const DEFAULT_SCENE := "res://terrain/grand_port.tscn"
const C := preload("res://terrain/vegetation_catalog.gd")
## [world x, world z, radius]: the Grand Port camp, and the Lion Mountain lookout
## (data/peaks.json lion_mountain, OSM node 1006773314).
const CLEARINGS := [[20400.0, 12614.0, 55.0], [18725.0, 12636.0, 70.0]]
const SLOPE_STEP := 4.0
const COARSE := 20.0  # rock situations are classified on this grid first

var scene: Node3D
var terrain: Terrain3D
var per_mesh: Array = []
var colliders := PackedFloat32Array()
var model_height := {}  # asset id -> height of LOD0 at scale 1
var patch_noise: Array[FastNoiseLite] = []


func _init() -> void:
	var path := DEFAULT_SCENE
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			path = arg.get_slice("=", 1)
	scene = load(path).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	terrain = scene.terrain
	var bounds: Rect2 = scene.get_map_bounds()
	for i in C.SPECIES.size():
		terrain.assets.set_mesh_asset(i, C.mesh_asset(i))
		per_mesh.append([])
		model_height[i] = _model_height(C.SPECIES[i]["scene"])
		var n := FastNoiseLite.new()
		n.seed = 100 + i
		n.frequency = 1.0 / C.PATCH_SIZE
		patch_noise.append(n)
	terrain.assets.update_mesh_list()

	var heroes := _place_heroes(bounds)
	_write_heroes(path, heroes)
	var seed := 1598
	for layer: String in C.LAYERS:
		seed += 1
		_scatter_layer(layer, seed, bounds, heroes)
	_scatter_rocks(bounds, heroes)
	_scatter_debris(bounds, heroes)

	for id in 32:
		terrain.instancer.clear_by_mesh(id)
	var total := 0
	for id in per_mesh.size():
		var transforms: Array[Transform3D] = []
		transforms.assign(per_mesh[id])
		terrain.instancer.add_transforms(id, transforms, PackedColorArray(), false)
		total += transforms.size()
		print("%s: %d" % [C.SPECIES[id]["name"], transforms.size()])
	print("instances total: %d" % total)
	terrain.instancer.update_mmis(-1, Vector2i.MAX, true)
	terrain.data.save_directory(terrain.data_directory)
	_write_colliders(path)
	print("saved regions")
	quit()


# ---------- trees and shrubs ----------

func _scatter_layer(layer: String, seed: int, bounds: Rect2, heroes: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var spacing: float = C.LAYERS[layer]["spacing"]
	var density: Dictionary = C.LAYERS[layer]["density"]
	var steps := Vector2i(bounds.size / spacing)
	var mult := PackedFloat32Array()
	mult.resize(C.SPECIES.size())
	for j in steps.y:
		for i in steps.x:
			var p := bounds.position + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * spacing
			var roll := rng.randf()
			var pick := rng.randf()
			var size := rng.randf()
			var yaw := rng.randf() * TAU
			var lean := Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.07, 0.07))
			var stretch := Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.85, 1.2), rng.randf_range(0.85, 1.15))
			var h: float = scene.get_height(p.x, p.y)
			var ground := C.ground_of(terrain.data.get_control_base_id(Vector3(p.x, h, p.y)), h)
			if roll > density[ground] or _in_clearing(p) or _near_hero(p, heroes):
				continue
			for k in mult.size():  # patchy mixes: each species has its own noise field
				var n := 0.5 + 0.5 * patch_noise[k].get_noise_2d(p.x, p.y)
				mult[k] = n * n * 2.5 + 0.06
			var idx := C.pick_species(ground, h, _slope(p, h), pick, layer, mult)
			if idx < 0:
				continue
			var sr: Vector2 = C.SPECIES[idx]["scale"]
			var s := lerpf(sr.x, sr.y, size * size)  # more small trees than giants
			var basis := Basis.from_euler(lean) * Basis(Vector3.UP, yaw) * Basis.from_scale(stretch * s)
			per_mesh[idx].append(Transform3D(basis, Vector3(p.x, h - 0.2, p.y)))


# ---------- rocks ----------

## Classifies the terrain on a coarse grid, then fills the rocky cells at ROCK_SPACING.
func _scatter_rocks(bounds: Rect2, heroes: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var nx := int(bounds.size.x / COARSE) + 1
	var nz := int(bounds.size.y / COARSE) + 1
	var heights := PackedFloat32Array()
	heights.resize(nx * nz)
	for j in nz:
		for i in nx:
			heights[j * nx + i] = scene.get_height(bounds.position.x + i * COARSE, bounds.position.y + j * COARSE)
	var boulders := [C.species_index("boulder_a"), C.species_index("boulder_b"), C.species_index("boulder_c")]
	var sub := int(COARSE / C.ROCK_SPACING)
	var counts := {}
	for j in range(1, nz - 1):
		for i in range(1, nx - 1):
			var kind := _situation(heights, nx, i, j, bounds)
			if kind == "":
				continue
			var rule: Dictionary = C.ROCKS[kind]
			for sj in sub:
				for si in sub:
					var p := bounds.position + Vector2(i * COARSE + (si + rng.randf()) * C.ROCK_SPACING, j * COARSE + (sj + rng.randf()) * C.ROCK_SPACING)
					var roll := rng.randf()
					var which: int = boulders[rng.randi() % boulders.size()]
					var u := rng.randf()
					var rot := Vector3(rng.randf_range(-0.45, 0.45), rng.randf() * TAU, rng.randf_range(-0.45, 0.45))
					var stretch := Vector3(rng.randf_range(0.7, 1.3), rng.randf_range(0.6, 1.2), rng.randf_range(0.7, 1.3))
					if roll > rule["share"] or _in_clearing(p) or _near_hero(p, heroes):
						continue
					var h: float = scene.get_height(p.x, p.y)
					if h < -0.8 and kind != "shore":
						continue
					var id := which
					var size_range: Vector2 = rule["size"]
					var s := lerpf(size_range.x, size_range.y, u * u)
					var basis := Basis.from_euler(rot) * Basis.from_scale(stretch * s)
					var sink: float = model_height[id] * s * stretch.y * 0.25
					var xf := Transform3D(basis, Vector3(p.x, h - sink, p.y))
					per_mesh[id].append(xf)
					counts[kind] = counts.get(kind, 0) + 1
					if model_height[id] * s * stretch.y - sink > C.COLLIDE_ABOVE:
						_add_collider(id, xf)
	print("rocks by situation: ", counts)


## Which rock situation a coarse cell is in ("" for none). Precedence matters.
func _situation(hs: PackedFloat32Array, nx: int, i: int, j: int, bounds: Rect2) -> String:
	var h := hs[j * nx + i]
	if h < -1.5:
		return ""
	var gx := (hs[j * nx + i + 1] - hs[j * nx + i - 1]) / (2.0 * COARSE)
	var gz := (hs[(j + 1) * nx + i] - hs[(j - 1) * nx + i]) / (2.0 * COARSE)
	var slope := rad_to_deg(atan(Vector2(gx, gz).length()))
	if slope >= 45.0:
		return ""  # cliff face: textured rock, no loose boulders on it
	var neighbours := 0.0
	var steep_near := false
	for dj in [-1, 0, 1]:
		for di in [-1, 0, 1]:
			if di == 0 and dj == 0:
				continue
			var hn := hs[(j + dj) * nx + i + di]
			neighbours += hn
			if absf(hn - h) / (COARSE * Vector2(di, dj).length()) > 1.0:  # > 45 degrees
				steep_near = true
	if steep_near and slope >= 18.0:
		return "scree"
	if h > 120.0 and h - neighbours / 8.0 > 3.0 and slope < 40.0:
		return "outcrop"
	var p := bounds.position + Vector2(i, j) * COARSE
	var base := terrain.data.get_control_base_id(Vector3(p.x, h, p.y))
	if base == C.TEX_RIVER_STONES or (base == C.TEX_MUD and h < 40.0):
		return "river"
	if base == C.TEX_SAND and h > -1.0:
		return "shore"
	if slope >= 12.0:
		return "slope"
	return ""


# ---------- forest debris ----------

func _scatter_debris(bounds: Rect2, heroes: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var kinds := [[C.species_index("log"), 0.65], [C.species_index("stump"), 0.35]]
	var steps := Vector2i(bounds.size / C.DEBRIS_SPACING)
	for j in steps.y:
		for i in steps.x:
			var p := bounds.position + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * C.DEBRIS_SPACING
			var roll := rng.randf()
			var pick := rng.randf()
			var yaw := rng.randf() * TAU
			var s := rng.randf_range(0.7, 1.35)
			var stretch := Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.8, 1.2), rng.randf_range(0.85, 1.15))
			if roll > C.DEBRIS_SHARE or _in_clearing(p) or _near_hero(p, heroes):
				continue
			var h: float = scene.get_height(p.x, p.y)
			var base := terrain.data.get_control_base_id(Vector3(p.x, h, p.y))
			if base != C.TEX_LEAF_LITTER and base != C.TEX_FOREST_FLOOR or _slope(p, h) > 30.0:
				continue
			var id: int = kinds[1][0]
			for k in kinds:
				pick -= k[1]
				if pick <= 0.0:
					id = k[0]
					break
			var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(stretch * s)
			var xf := Transform3D(basis, Vector3(p.x, h - 0.1, p.y))
			per_mesh[id].append(xf)
			_add_collider(id, xf)


# ---------- hero trees ----------

## One chance per HERO grid cell, at a random flat forest spot inside it.
func _place_heroes(bounds: Rect2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var grid: float = C.HERO["grid"]
	var out := []
	var steps := Vector2i(bounds.size / grid)
	for j in steps.y:
		for i in steps.x:
			if rng.randf() > C.HERO["chance"]:
				continue
			for attempt in 12:
				var p := bounds.position + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * grid
				var h: float = scene.get_height(p.x, p.y)
				var ground := C.ground_of(terrain.data.get_control_base_id(Vector3(p.x, h, p.y)), h)
				if C.hero_allowed(ground, h, _slope(p, h)) and not _in_clearing(p):
					out.append([p.x, h - 0.15, p.y, rng.randf() * TAU])
					break
	print("hero trees: %d" % out.size())
	return out


func _write_heroes(scene_path: String, heroes: Array) -> void:
	var json_path := scene_path.get_basename() + "_hero_trees.json"
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"trees": heroes}))
	f.close()
	print("wrote ", json_path)


# ---------- helpers ----------

func _add_collider(id: int, xf: Transform3D) -> void:
	colliders.append(id)
	for c in 3:
		colliders.append(xf.basis[c].x)
		colliders.append(xf.basis[c].y)
		colliders.append(xf.basis[c].z)
	colliders.append(xf.origin.x)
	colliders.append(xf.origin.y)
	colliders.append(xf.origin.z)


func _write_colliders(scene_path: String) -> void:
	var bin_path := scene_path.get_basename() + "_colliders.bin"
	var f := FileAccess.open(bin_path, FileAccess.WRITE)
	f.store_buffer(colliders.to_byte_array())
	f.close()
	print("wrote %s (%d colliders)" % [bin_path, colliders.size() / 13])


func _model_height(scene_path: String) -> float:
	var inst: Node = load(scene_path).instantiate()
	var h := 1.0
	for mi: MeshInstance3D in inst.find_children("*LOD0", "MeshInstance3D", true, false):
		h = mi.mesh.get_aabb().size.y
	inst.free()
	return h


func _slope(p: Vector2, h: float) -> float:
	var hx: float = scene.get_height(p.x + SLOPE_STEP, p.y)
	var hz: float = scene.get_height(p.x, p.y + SLOPE_STEP)
	var n := Vector3(h - hx, SLOPE_STEP, h - hz).normalized()
	return rad_to_deg(acos(clampf(n.y, -1.0, 1.0)))


func _in_clearing(p: Vector2) -> bool:
	for c in CLEARINGS:
		if Vector2(c[0], c[1]).distance_to(p) < c[2]:
			return true
	return false


var _hero_cells := {}


func _near_hero(p: Vector2, heroes: Array) -> bool:
	var r: float = C.HERO["clear_radius"]
	if _hero_cells.is_empty() and not heroes.is_empty():
		for t in heroes:
			var key := Vector2i(floori(t[0] / 50.0), floori(t[2] / 50.0))
			if not _hero_cells.has(key):
				_hero_cells[key] = []
			_hero_cells[key].append(t)
	var cell := Vector2i(floori(p.x / 50.0), floori(p.y / 50.0))
	for dj in [-1, 0, 1]:
		for di in [-1, 0, 1]:
			for t in _hero_cells.get(cell + Vector2i(di, dj), []):
				if absf(t[0] - p.x) < r and absf(t[2] - p.y) < r:
					return true
	return false
