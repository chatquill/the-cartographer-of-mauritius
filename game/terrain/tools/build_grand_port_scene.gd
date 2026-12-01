extends SceneTree
## Builds res://terrain/grand_port.tscn from the imported Terrain3D data and packed textures.
## Run by tools/terrain/run.py after import_regions.gd. Safe to re-run.

const DATA_DIR := "res://terrain/data/grand_port"
const OUT_SCENE := "res://terrain/grand_port.tscn"
const TEX_DIR := "res://terrain/textures"
const ASSETS_PATH := "res://terrain/grand_port_assets.tres"
const MATERIAL_PATH := "res://terrain/grand_port_material.tres"
const REGION_SIZE := 1024
const VERTEX_SPACING := 4.0
# Grand Port slice regions rx 3..5, rz 2..5 (tools/terrain/config.py SLICE_GRAND_PORT).
const BOUNDS := Rect2(3 * 4096.0, 2 * 4096.0, 3 * 4096.0, 4 * 4096.0)
const SEA_MARGIN := 8000.0

# id, name, uv_scale (Terrain3D default 0.1), albedo tint, normal depth.
# Ids and order match tools/terrain/config.py TEXTURES and control.py.
# Detiling rotation/shift break up repeats; stronger normals give the ground relief.
const TEXTURES := [
	[0, "sand", 0.12, Color(1.0, 0.97, 0.92), 1.4],
	[1, "grass", 0.18, Color(0.86, 0.95, 0.74), 1.6],
	[2, "forest_floor", 0.2, Color(0.82, 0.8, 0.7), 1.8],
	[3, "rock", 0.05, Color(0.55, 0.55, 0.56), 2.2],  # cliff_side, darkened toward basalt
	[4, "mud", 0.15, Color(0.85, 0.82, 0.75), 1.6],
	[5, "river_stones", 0.12, Color(1, 1, 1), 1.8],
	[6, "leaf_litter", 0.22, Color(0.9, 0.86, 0.78), 1.8],
	[7, "laterite", 0.16, Color(0.95, 0.9, 0.86), 1.8],
]
const DETILING_ROTATION := 0.35
const DETILING_SHIFT := 0.4


func _initialize() -> void:
	quit(await _build())


func _build() -> int:
	var root := Node3D.new()
	root.name = "GrandPort"
	root.set_script(load("res://terrain/terrain_slice.gd"))
	root.set("map_bounds", BOUNDS)

	var terrain := Terrain3D.new()
	terrain.name = "Terrain3D"
	root.add_child(terrain)
	terrain.owner = root
	get_root().add_child(root)
	await process_frame
	# Region size only sticks once the node is in the tree.
	terrain.change_region_size(REGION_SIZE)
	terrain.vertex_spacing = VERTEX_SPACING
	terrain.material = _material()
	terrain.assets = _assets()
	if terrain.assets == null:
		return 1
	terrain.data_directory = DATA_DIR
	await process_frame
	print("terrain: %d regions, region size %d" % [terrain.data.get_region_count(), terrain.get_region_size()])
	if terrain.data.get_region_count() == 0:
		push_error("no terrain data in " + DATA_DIR + "; run tools/terrain/run.py first")
		return 1

	var sea := _sea()
	root.add_child(sea)
	sea.owner = root

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT_SCENE)
	print("saved %s: %s" % [OUT_SCENE, error_string(err)])
	root.queue_free()
	return 0 if err == OK else 1


func _material() -> Terrain3DMaterial:
	var mat := Terrain3DMaterial.new()
	mat.show_checkered = false
	mat.auto_shader_enabled = false
	mat.macro_variation_enabled = true  # large-scale colour variation hides tiling
	mat.projection_enabled = true  # side projection on steep slopes, no stretched rock
	ResourceSaver.save(mat, MATERIAL_PATH)
	return load(MATERIAL_PATH)


func _assets() -> Terrain3DAssets:
	var assets := Terrain3DAssets.new()
	var list: Array[Terrain3DTextureAsset] = []
	for t: Array in TEXTURES:
		var ta := Terrain3DTextureAsset.new()
		ta.name = t[1]
		ta.id = t[0]
		ta.uv_scale = t[2]
		ta.albedo_color = t[3]
		ta.normal_depth = t[4]
		ta.detiling_rotation = DETILING_ROTATION
		ta.detiling_shift = DETILING_SHIFT
		ta.albedo_texture = load("%s/%s_albedo_height.png" % [TEX_DIR, t[1]])
		ta.normal_texture = load("%s/%s_normal_rough.png" % [TEX_DIR, t[1]])
		if ta.albedo_texture == null or ta.normal_texture == null:
			push_error("missing packed texture for " + t[1])
			return null
		list.append(ta)
	assets.texture_list = list
	var meshes: Array[Terrain3DMeshAsset] = []
	for i in VegetationCatalog.SPECIES.size():
		meshes.append(VegetationCatalog.mesh_asset(i))
	assets.mesh_list = meshes
	ResourceSaver.save(assets, ASSETS_PATH)
	return load(ASSETS_PATH)


func _sea() -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = BOUNDS.size + Vector2.ONE * SEA_MARGIN * 2.0
	mesh.subdivide_width = 0
	mesh.subdivide_depth = 0
	# Hand-written .tres: the headless dummy renderer cannot read shader defaults.
	mesh.material = load("res://terrain/water/sea_material.tres")
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(BOUNDS.get_center().x, 0.0, BOUNDS.get_center().y)
	return mi
