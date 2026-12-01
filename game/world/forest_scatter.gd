class_name ForestScatter
extends Node3D
## Placeholder forest: low-poly trees and shrubs scattered around the player in square
## chunks, built a few per frame and freed when far away. 1598 Mauritius was forested
## from coast to summit, so trees grow on all dry land; the (modern) forest mask only
## makes them denser. Nothing grows on water, beaches, cliffs, steep slopes or at camps.
## Each chunk has a detailed tree mesh up close and a cheap blob far away.
## Placeholder: no collision, no wind.

@export var water_mask: Texture2D
@export var beach_mask: Texture2D
@export var cliff_mask: Texture2D
@export var forest_mask: Texture2D
## World x/z rectangle the masks cover.
@export var mask_bounds := Rect2()
@export var chunk_size := 256.0
@export var view_distance := 2500.0
@export var near_distance := 500.0
@export var shrub_distance := 220.0
@export var spacing := 9.0
@export var shrub_spacing := 4.5
@export var forest_density := 0.85
@export var other_density := 0.65
@export var shrub_density := 0.45
@export var max_slope_deg := 38.0
@export var min_height := 1.2
@export var clearing_radius := 30.0
@export var chunks_per_frame := 3

const TRUNK := Color(0.33, 0.25, 0.18)
const LEAVES := Color(0.22, 0.4, 0.17)
const SHRUB := Color(0.25, 0.43, 0.18)

var _chunks := {}  # Vector2i -> Node3D (or null for empty chunks)
var _shrub_chunks := {}
var _images := {}
var _tree_near: ArrayMesh
var _tree_far: ArrayMesh
var _shrub: ArrayMesh
var _slope_min_normal_y := 0.0


func _ready() -> void:
	_slope_min_normal_y = cos(deg_to_rad(max_slope_deg))
	for key in ["water", "beach", "cliff", "forest"]:
		var tex: Texture2D = get(key + "_mask")
		if tex:
			_images[key] = tex.get_image()
	_tree_near = _build_tree_mesh(8, 4)
	_tree_far = _build_tree_mesh(5, 2)
	_shrub = _build_shrub_mesh()


func _process(_delta: float) -> void:
	var player: Node3D = Game.player
	var level: Node = Game.level
	if player == null or level == null or not level.has_method("ground_height"):
		return
	var centre := Vector2i(floori(player.global_position.x / chunk_size), floori(player.global_position.z / chunk_size))
	var budget := [chunks_per_frame]
	_update(_shrub_chunks, centre, ceili(shrub_distance / chunk_size), budget, _build_shrubs, level)
	_update(_chunks, centre, ceili(view_distance / chunk_size), budget, _build_trees, level)


## Builds missing chunks within `reach` (nearest rings first) and frees ones outside it.
func _update(chunks: Dictionary, centre: Vector2i, reach: int, budget: Array, builder: Callable, level: Node) -> void:
	var wanted := {}
	for r in reach + 1:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var key := centre + Vector2i(dx, dz)
				wanted[key] = true
				if not chunks.has(key) and budget[0] > 0:
					chunks[key] = builder.call(key, level)
					budget[0] -= 1
	for key in chunks.keys():
		if not wanted.has(key):
			if chunks[key]:
				chunks[key].queue_free()
			chunks.erase(key)


func _build_trees(key: Vector2i, level: Node) -> Node3D:
	var data := _layer_data(key, level, spacing, 0, func(forest: bool) -> float: return forest_density if forest else other_density, 0.75, 1.35)
	if data.is_empty():
		return null
	var chunk := Node3D.new()
	add_child(chunk)
	_add_layer(chunk, _tree_near, data, 0.0, near_distance, true)
	_add_layer(chunk, _tree_far, data, near_distance, view_distance, false)
	return chunk


func _build_shrubs(key: Vector2i, level: Node) -> Node3D:
	var data := _layer_data(key, level, shrub_spacing, 1, func(_f: bool) -> float: return shrub_density, 0.6, 1.5)
	if data.is_empty():
		return null
	var chunk := Node3D.new()
	add_child(chunk)
	_add_layer(chunk, _shrub, data, 0.0, shrub_distance + chunk_size, false)
	return chunk


func _layer_data(key: Vector2i, level: Node, step: float, salt: int, density: Callable, min_scale: float, max_scale: float) -> Array:
	var origin := Vector2(key) * chunk_size
	if mask_bounds.has_area() and not mask_bounds.intersects(Rect2(origin, Vector2.ONE * chunk_size)):
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(key.x, key.y, salt))
	var data := _scatter(origin, step, rng, level, Game.travel_positions.values(), density, min_scale, max_scale)
	return [] if data[0].is_empty() else data


## Returns [transforms, colors] for one layer of a chunk.
func _scatter(origin: Vector2, step: float, rng: RandomNumberGenerator, level: Node, clearings: Array, density: Callable, min_scale: float, max_scale: float) -> Array:
	var transforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	var steps := int(chunk_size / step)
	for j in steps:
		for i in steps:
			var p := origin + (Vector2(i, j) + Vector2(rng.randf(), rng.randf())) * step
			var roll := rng.randf()
			var s := rng.randf_range(min_scale, max_scale)
			var turn := rng.randf() * TAU
			var tint := Color(rng.randf_range(0.8, 1.15), rng.randf_range(0.85, 1.15), rng.randf_range(0.75, 1.05))
			if roll > density.call(_mask(p, "forest")) or not _can_grow(p, level, clearings):
				continue
			var y: float = level.ground_height(p.x, p.y)
			var basis := Basis(Vector3.UP, turn).scaled(Vector3(s, s, s))
			transforms.append(Transform3D(basis, Vector3(p.x, y - 0.2, p.y)))
			colors.append(tint)
	return [transforms, colors]


func _add_layer(parent: Node3D, mesh: Mesh, data: Array, from: float, to: float, shadows: bool) -> void:
	var transforms: Array[Transform3D] = data[0]
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k, transforms[k])
		mm.set_instance_color(k, data[1][k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_begin = from
	mmi.visibility_range_end = to
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


func _can_grow(p: Vector2, level: Node, clearings: Array) -> bool:
	if _mask(p, "water") or _mask(p, "beach") or _mask(p, "cliff"):
		return false
	var h: float = level.ground_height(p.x, p.y)
	if is_nan(h) or h < min_height:
		return false
	var hx: float = level.ground_height(p.x + 4.0, p.y)
	var hz: float = level.ground_height(p.x, p.y + 4.0)
	if Vector3(h - hx, 4.0, h - hz).normalized().y < _slope_min_normal_y:
		return false
	for c: Vector3 in clearings:
		if Vector2(c.x, c.z).distance_to(p) < clearing_radius:
			return false
	return true


func _mask(p: Vector2, key: String) -> bool:
	var img: Image = _images.get(key)
	if img == null or not mask_bounds.has_area():
		return false
	var uv := (p - mask_bounds.position) / mask_bounds.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return false
	return img.get_pixel(int(uv.x * img.get_width()), int(uv.y * img.get_height())).r > 0.5


## Broadleaf tree about 10 m tall: short trunk, wide rounded crown of three blobs.
func _build_tree_mesh(segments: int, rings: int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	_append(mesh, [[PlaceholderMeshes.cylinder(0.3, 0.45, 5.0, maxi(segments - 2, 4)), Vector3(0, 2.5, 0)]], TRUNK)
	var blobs := []
	for b in [[Vector3(0, 7.0, 0), 4.0], [Vector3(2.4, 6.0, 0.8), 2.9], [Vector3(-2.0, 6.3, -1.2), 3.1]]:
		var sphere := SphereMesh.new()
		sphere.radius = b[1]
		sphere.height = b[1] * 1.4
		sphere.radial_segments = segments
		sphere.rings = rings
		blobs.append([sphere, b[0]])
	_append(mesh, blobs, LEAVES)
	return mesh


func _build_shrub_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var parts := []
	for b in [[Vector3(0, 0.5, 0), 1.0], [Vector3(0.8, 0.35, 0.3), 0.7]]:
		var sphere := SphereMesh.new()
		sphere.radius = b[1]
		sphere.height = b[1] * 1.3
		sphere.radial_segments = 6
		sphere.rings = 3
		parts.append([sphere, b[0]])
	_append(mesh, parts, SHRUB)
	return mesh


## parts: Array of [Mesh, offset]. Adds them as one surface with one material.
func _append(target: ArrayMesh, parts: Array, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		st.append_from(part[0], 0, Transform3D(Basis(), part[1]))
	st.generate_normals()
	target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	target.surface_set_material(target.get_surface_count() - 1, mat)
