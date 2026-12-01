extends SceneTree
## Places CC0 trees (mesh assets 0 and 1 in grand_port_assets.tres) on the Grand Port slice with the Terrain3D instancer and saves them
## into the region data. Re-run after changing the terrain, masks or rules:
##   godot --headless --path game -s res://terrain/tools/bake_vegetation.gd
##
## Rules: 1598 Mauritius was forested coast to summit, so trees grow on all dry land; the
## (modern) OSM forest mask only makes them denser. None on water, beaches, cliffs, slopes
## steeper than MAX_SLOPE, below MIN_HEIGHT, or in the camp clearing.

const SCENE := "res://terrain/grand_port.tscn"
const TREES := ["res://assets/plants/island_tree_01/island_tree_01.gltf", "res://assets/plants/island_tree_02/island_tree_02.gltf"]
const MASKS := "res://terrain/masks/grand_port_%s.png"
const SPACING := 9.0
const FOREST_DENSITY := 0.9
const OTHER_DENSITY := 0.5
const MAX_SLOPE := 40.0
const MIN_HEIGHT := 1.2
const SCALE_MIN := 1.9
const SCALE_MAX := 3.1
## [world x, world z, radius]: the Grand Port camp, and the open lookout at the Lion
## Mountain cairn (data/peaks.json lion_mountain, OSM node 1006773314).
const CLEARINGS := [[20400.0, 12614.0, 55.0], [18725.0, 12636.0, 70.0]]
const LOD_RANGES := [15.0, 45.0, 150.0, 1400.0]


func _init() -> void:
	var scene: Node3D = load(SCENE).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var terrain: Terrain3D = scene.terrain
	var bounds: Rect2 = scene.get_map_bounds()
	var masks := {}
	for key in ["water", "beach", "cliff", "forest"]:
		masks[key] = (load(MASKS % key) as Texture2D).get_image()
	_setup_assets(terrain)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1598
	var per_mesh: Array = [[], []]
	var min_normal_y := cos(deg_to_rad(MAX_SLOPE))
	var steps := Vector2i(bounds.size / SPACING)
	for j in steps.y:
		for i in steps.x:
			var p := bounds.position + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * SPACING
			var roll := rng.randf()
			var mesh_id := rng.randi_range(0, TREES.size() - 1)
			var s := rng.randf_range(SCALE_MIN, SCALE_MAX)
			var yaw := rng.randf() * TAU
			var tilt := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
			if _blocked(p, bounds, masks):
				continue
			if roll > (FOREST_DENSITY if _mask(p, bounds, masks["forest"]) else OTHER_DENSITY):
				continue
			var h: float = scene.get_height(p.x, p.y)
			if h < MIN_HEIGHT or _too_steep(scene, p, h, min_normal_y) or _in_clearing(p):
				continue
			var basis := Basis.from_euler(tilt) * Basis(Vector3.UP, yaw)
			per_mesh[mesh_id].append(Transform3D(basis.scaled(Vector3.ONE * s), Vector3(p.x, h - 0.2, p.y)))
	for id in per_mesh.size():
		terrain.instancer.clear_by_mesh(id)
		var transforms: Array[Transform3D] = []
		transforms.assign(per_mesh[id])
		terrain.instancer.add_transforms(id, transforms, PackedColorArray(), false)
		print("tree mesh %d: %d instances" % [id, transforms.size()])
	terrain.instancer.update_mmis(-1, Vector2i.MAX, true)
	terrain.data.save_directory(terrain.data_directory)
	# Don't re-save grand_port_assets.tres here: headless Terrain3D drops its texture list.
	# The mesh assets above must match the ones written in that file.
	print("saved regions")
	quit()


func _setup_assets(terrain: Terrain3D) -> void:
	for id in TREES.size():
		var ma := Terrain3DMeshAsset.new()
		ma.name = TREES[id].get_file().get_basename()
		ma.id = id
		ma.scene_file = load(TREES[id])
		for lod in LOD_RANGES.size():
			ma.set_lod_range(lod, LOD_RANGES[lod])
		ma.last_lod = LOD_RANGES.size() - 1
		ma.last_shadow_lod = 2
		ma.shadow_impostor = 2  # LOD2 draws the shadows of LOD0-1: tree shadows were ~11 ms
		ma.fade_margin = 6.0
		terrain.assets.set_mesh_asset(id, ma)
	terrain.assets.update_mesh_list()


func _blocked(p: Vector2, bounds: Rect2, masks: Dictionary) -> bool:
	return _mask(p, bounds, masks["water"]) or _mask(p, bounds, masks["beach"]) or _mask(p, bounds, masks["cliff"])


func _mask(p: Vector2, bounds: Rect2, img: Image) -> bool:
	var uv := (p - bounds.position) / bounds.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return true
	return img.get_pixel(int(uv.x * img.get_width()), int(uv.y * img.get_height())).r > 0.5


func _too_steep(scene: Node3D, p: Vector2, h: float, min_normal_y: float) -> bool:
	var hx: float = scene.get_height(p.x + 4.0, p.y)
	var hz: float = scene.get_height(p.x, p.y + 4.0)
	return Vector3(h - hx, 4.0, h - hz).normalized().y < min_normal_y


func _in_clearing(p: Vector2) -> bool:
	for c in CLEARINGS:
		if Vector2(c[0], c[1]).distance_to(p) < c[2]:
			return true
	return false
