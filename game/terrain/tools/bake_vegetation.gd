extends SceneTree
## Places trees on a terrain scene with the Terrain3D instancer and saves them into the
## region data. Species and rules: res://terrain/vegetation_catalog.gd. Placement reads the
## ground painted by tools/terrain/control.py (forest litter, grass, sand, rock, mud),
## height and slope, so it works for any terrain extent (whole island included).
##
##   godot --headless --path game -s res://terrain/tools/bake_vegetation.gd [-- --scene=res://terrain/grand_port.tscn]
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


func _init() -> void:
	var path := DEFAULT_SCENE
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			path = arg.get_slice("=", 1)
	var scene: Node3D = load(path).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var terrain: Terrain3D = scene.terrain
	var bounds: Rect2 = scene.get_map_bounds()
	for i in C.SPECIES.size():
		terrain.assets.set_mesh_asset(i, C.mesh_asset(i))
	terrain.assets.update_mesh_list()

	var heroes := _place_heroes(scene, terrain, bounds)
	_write_heroes(path, heroes)
	var per_mesh: Array = []
	for i in C.SPECIES.size():
		per_mesh.append([])
	var seed := 1598
	for layer: String in C.LAYERS:
		seed += 1
		_scatter_layer(layer, seed, scene, terrain, bounds, heroes, per_mesh)
	for id in 16:
		terrain.instancer.clear_by_mesh(id)
	var total := 0
	for id in per_mesh.size():
		var transforms: Array[Transform3D] = []
		transforms.assign(per_mesh[id])
		terrain.instancer.add_transforms(id, transforms, PackedColorArray(), false)
		total += transforms.size()
		print("%s: %d" % [C.SPECIES[id]["name"], transforms.size()])
	print("trees total: %d" % total)
	terrain.instancer.update_mmis(-1, Vector2i.MAX, true)
	terrain.data.save_directory(terrain.data_directory)
	print("saved regions")
	quit()


func _scatter_layer(layer: String, seed: int, scene: Node3D, terrain: Terrain3D, bounds: Rect2, heroes: Array, per_mesh: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var spacing: float = C.LAYERS[layer]["spacing"]
	var density: Dictionary = C.LAYERS[layer]["density"]
	var steps := Vector2i(bounds.size / spacing)
	for j in steps.y:
		for i in steps.x:
			var p := bounds.position + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * spacing
			var roll := rng.randf()
			var pick := rng.randf()
			var size := rng.randf()
			var yaw := rng.randf() * TAU
			var tilt := Vector3(rng.randf_range(-0.04, 0.04), 0.0, rng.randf_range(-0.04, 0.04))
			var h: float = scene.get_height(p.x, p.y)
			var ground := C.ground_of(terrain.data.get_control_base_id(Vector3(p.x, h, p.y)), h)
			if roll > density[ground] or _in_clearing(p) or _near_hero(p, heroes):
				continue
			var idx := C.pick_species(ground, h, _slope(scene, p, h), pick, layer)
			if idx < 0:
				continue
			var sr: Vector2 = C.SPECIES[idx]["scale"]
			var s := lerpf(sr.x, sr.y, size * size)  # more small trees than giants
			var basis := Basis.from_euler(tilt) * Basis(Vector3.UP, yaw)
			per_mesh[idx].append(Transform3D(basis.scaled(Vector3.ONE * s), Vector3(p.x, h - 0.2, p.y)))


## One chance per HERO grid cell, at a random flat forest spot inside it.
func _place_heroes(scene: Node3D, terrain: Terrain3D, bounds: Rect2) -> Array:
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
				if C.hero_allowed(ground, h, _slope(scene, p, h)) and not _in_clearing(p):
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


func _near_hero(p: Vector2, heroes: Array) -> bool:
	var r: float = C.HERO["clear_radius"]
	for t in heroes:
		if absf(t[0] - p.x) < r and absf(t[2] - p.y) < r:
			return true
	return false


func _slope(scene: Node3D, p: Vector2, h: float) -> float:
	var hx: float = scene.get_height(p.x + SLOPE_STEP, p.y)
	var hz: float = scene.get_height(p.x, p.y + SLOPE_STEP)
	var n := Vector3(h - hx, SLOPE_STEP, h - hz).normalized()
	return rad_to_deg(acos(clampf(n.y, -1.0, 1.0)))


func _in_clearing(p: Vector2) -> bool:
	for c in CLEARINGS:
		if Vector2(c[0], c[1]).distance_to(p) < c[2]:
			return true
	return false
