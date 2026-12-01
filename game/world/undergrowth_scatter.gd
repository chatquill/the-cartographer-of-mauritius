class_name UndergrowthScatter
extends Node3D
## Ferns, shrubs and broad-leaved understory plants (CC0 Poly Haven models) scattered
## around the player in small chunks, built a few per frame and freed when far away.
## Trees come from the Terrain3D instancer (terrain/tools/bake_vegetation.gd); undergrowth
## would be millions of instances, too many to store, so it is generated near the player.
## Each chunk has one MultiMesh per plant and LOD, switched by visibility range.
## Placeholder rules: denser where the forest mask is, none on water, beach, cliffs,
## steep slopes or near camps. No collision.

@export var water_mask: Texture2D
@export var beach_mask: Texture2D
@export var cliff_mask: Texture2D
@export var forest_mask: Texture2D
@export var mask_bounds := Rect2()
## Plant scenes with meshes named ...LOD0, ...LOD1, ...LOD2.
@export var plants: Array[PackedScene] = []
## Relative frequency of each plant (same order as plants).
@export var weights: PackedFloat32Array = PackedFloat32Array()
@export var chunk_size := 32.0
@export var lod_ranges := PackedFloat32Array([22.0, 55.0, 110.0])
@export var spacing := 2.6
## Used when the terrain has no painted ground (e.g. the test island): forest mask or not.
@export var forest_density := 0.55
@export var other_density := 0.3
## Per painted ground type (VegetationCatalog.Ground), used when the terrain has them.
@export var density_forest := 0.55
@export var density_open := 0.3
@export var density_shore := 0.0
@export var density_rock := 0.05
@export var density_wet := 0.4
@export var max_slope_deg := 40.0
@export var min_height := 1.0
@export var clearing_radius := 12.0
@export var chunks_per_frame := 2
## Height grid step inside a chunk (heights and slopes come from this grid).
@export var grid_step := 2.0
@export var scale_range := Vector2(0.8, 1.6)
## With two plants: > 0 mixes them in patches of about this many metres (plant 1 where a
## world-space noise is high, plant 0 where it is low) instead of evenly.
@export var patch_size := 0.0
## Push the player's position to the `player_position` shader global (grass bending).
@export var drive_player_global := false
## Small plants under trees are mostly in shade already; shadows cost a lot here.
@export var cast_shadows := false

var _chunks := {}
var _images := {}
var _plant_lods: Array = []  # per plant: Array[Mesh] for LOD0..2
var _weight_total := 0.0
var _slope_min_normal_y := 0.0


var _patch_noise := FastNoiseLite.new()


func _ready() -> void:
	_patch_noise.frequency = 1.0 / maxf(patch_size, 1.0)
	_patch_noise.seed = 1598
	_slope_min_normal_y = cos(deg_to_rad(max_slope_deg))
	for key in ["water", "beach", "cliff", "forest"]:
		var tex: Texture2D = get(key + "_mask")
		if tex:
			_images[key] = tex.get_image()
	for scene in plants:
		_plant_lods.append(_lod_meshes(scene))
	for i in plants.size():
		_weight_total += weights[i] if i < weights.size() else 1.0


func _lod_meshes(scene: PackedScene) -> Array:
	var inst := scene.instantiate()
	var found := {}
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		var at := n.rfind("LOD")
		if at >= 0:
			found[int(n.substr(at + 3))] = mi.mesh
	inst.free()
	var meshes: Array = []
	for lod in lod_ranges.size():
		meshes.append(found.get(lod, found.get(found.keys().max() if not found.is_empty() else 0)))
	return meshes


func _process(_delta: float) -> void:
	var player: Node3D = Game.player
	var level: Node = Game.level
	if player == null or level == null or not level.has_method("ground_height") or _plant_lods.is_empty():
		return
	if drive_player_global:
		RenderingServer.global_shader_parameter_set(&"player_position", player.global_position)
	var centre := Vector2i(floori(player.global_position.x / chunk_size), floori(player.global_position.z / chunk_size))
	var reach := ceili(lod_ranges[lod_ranges.size() - 1] / chunk_size)
	var budget := chunks_per_frame
	var wanted := {}
	for r in reach + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var key := centre + Vector2i(dx, dz)
				wanted[key] = true
				if not _chunks.has(key) and budget > 0:
					_chunks[key] = _build_chunk(key, level)
					budget -= 1
	for key in _chunks.keys():
		if not wanted.has(key):
			if _chunks[key]:
				_chunks[key].queue_free()
			_chunks.erase(key)


func _build_chunk(key: Vector2i, level: Node) -> Node3D:
	var origin := Vector2(key) * chunk_size
	if mask_bounds.has_area() and not mask_bounds.intersects(Rect2(origin, Vector2.ONE * chunk_size)):
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var clearings := Game.travel_positions.values()
	var grid := _height_grid(origin, level)
	var per_plant: Array = []
	for i in plants.size():
		per_plant.append([])
	var steps := int(chunk_size / spacing)
	for j in steps:
		for i in steps:
			var p := origin + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * spacing
			var roll := rng.randf()
			var pick := _pick_patchy(p, rng.randf()) if patch_size > 0.0 else _pick(rng.randf() * _weight_total)
			var stretch := Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.75, 1.3), rng.randf_range(0.8, 1.2))
			var lean := Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12))
			var s := rng.randf_range(scale_range.x, scale_range.y)
			var yaw := rng.randf() * TAU
			if roll > _density(p, level):
				continue
			var h := _ground(p, origin, grid, clearings)
			if is_nan(h):
				continue
			var basis := Basis.from_euler(lean) * Basis(Vector3.UP, yaw) * Basis.from_scale(stretch * s)
			per_plant[pick].append(Transform3D(basis, Vector3(p.x, h - 0.05, p.y)))
	var chunk := Node3D.new()
	chunk.position = Vector3(origin.x + chunk_size * 0.5, 0.0, origin.y + chunk_size * 0.5)
	add_child(chunk)
	for k in plants.size():
		if per_plant[k].is_empty():
			continue
		for lod in lod_ranges.size():
			_add_mmi(chunk, _plant_lods[k][lod], per_plant[k], 0.0 if lod == 0 else lod_ranges[lod - 1], lod_ranges[lod], cast_shadows and lod == 0)
	return chunk


func _density(p: Vector2, level: Node) -> float:
	var tex: int = level.ground_texture(p.x, p.y) if level.has_method("ground_texture") else -1
	if tex < 0:
		return forest_density if _mask(p, "forest") else other_density
	match VegetationCatalog.ground_of(tex, 1.0):
		VegetationCatalog.Ground.FOREST:
			return density_forest
		VegetationCatalog.Ground.OPEN:
			return density_open
		VegetationCatalog.Ground.SHORE:
			return density_shore
		VegetationCatalog.Ground.ROCK:
			return density_rock
		VegetationCatalog.Ground.WET:
			return density_wet
	return 0.0


## Each plant has its own noise field, so mixes change from patch to patch.
func _pick_patchy(p: Vector2, roll: float) -> int:
	var w := PackedFloat32Array()
	var total := 0.0
	for i in plants.size():
		var base: float = weights[i] if i < weights.size() else 1.0
		var n := 0.5 + 0.5 * _patch_noise.get_noise_3d(p.x, p.y, i * 97.0)
		var wi := base * pow(n, 3.0) + base * 0.03
		w.append(wi)
		total += wi
	var x := roll * total
	for i in w.size():
		x -= w[i]
		if x <= 0.0:
			return i
	return w.size() - 1


func _pick(x: float) -> int:
	for i in plants.size():
		x -= weights[i] if i < weights.size() else 1.0
		if x <= 0.0:
			return i
	return plants.size() - 1


## One height lookup per grid point instead of three per plant (much cheaper per chunk).
func _height_grid(origin: Vector2, level: Node) -> PackedFloat32Array:
	var n := int(chunk_size / grid_step) + 2
	var grid := PackedFloat32Array()
	grid.resize(n * n)
	for j in n:
		for i in n:
			grid[j * n + i] = level.ground_height(origin.x + i * grid_step, origin.y + j * grid_step)
	return grid


func _ground(p: Vector2, origin: Vector2, grid: PackedFloat32Array, clearings: Array) -> float:
	if _mask(p, "water") or _mask(p, "beach") or _mask(p, "cliff"):
		return NAN
	var n := int(chunk_size / grid_step) + 2
	var g := (p - origin) / grid_step
	var i := clampi(int(g.x), 0, n - 2)
	var j := clampi(int(g.y), 0, n - 2)
	var h00 := grid[j * n + i]
	var h10 := grid[j * n + i + 1]
	var h01 := grid[(j + 1) * n + i]
	var h11 := grid[(j + 1) * n + i + 1]
	var tx := g.x - i
	var tz := g.y - j
	var h := lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
	if is_nan(h) or h < min_height:
		return NAN
	var normal := Vector3((h00 - h10 + h01 - h11) * 0.5, 2.0 * grid_step * 0.5 * 2.0, (h00 - h01 + h10 - h11) * 0.5).normalized()
	if normal.y < _slope_min_normal_y:
		return NAN
	for c: Vector3 in clearings:
		if Vector2(c.x, c.z).distance_to(p) < clearing_radius:
			return NAN
	return h


func _add_mmi(chunk: Node3D, mesh: Mesh, transforms: Array, from: float, to: float, shadows: bool) -> void:
	if mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	var inv := chunk.transform.affine_inverse()
	for k in transforms.size():
		mm.set_instance_transform(k, inv * transforms[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_begin = from
	mmi.visibility_range_end = to
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mmi)


func _mask(p: Vector2, key: String) -> bool:
	var img: Image = _images.get(key)
	if img == null or not mask_bounds.has_area():
		return false
	var uv := (p - mask_bounds.position) / mask_bounds.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return false
	return img.get_pixel(int(uv.x * img.get_width()), int(uv.y * img.get_height())).r > 0.5
