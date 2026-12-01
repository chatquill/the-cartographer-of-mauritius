class_name PropColliders
extends Node3D
## Collision for the instanced boulders, logs and stumps (the Terrain3D instancer has none).
## The bake writes their transforms to <scene>_colliders.bin; this node builds convex
## shapes only in grid cells near the player and frees them when far, so rocks and logs
## are real obstacles without millions of physics bodies.

@export_file("*.bin") var colliders := ""
@export var cell_size := 64.0
@export var radius := 90.0
@export var cells_per_frame := 2

const C := preload("res://terrain/vegetation_catalog.gd")
const RECORD := 13  # asset id, basis (9), origin (3)

var _cells := {}      # Vector2i -> PackedInt32Array of record offsets
var _live := {}       # Vector2i -> StaticBody3D
var _data := PackedFloat32Array()
var _shapes := {}     # asset id -> ConvexPolygonShape3D


func _ready() -> void:
	if colliders == "" or not FileAccess.file_exists(colliders):
		return
	_data = FileAccess.get_file_as_bytes(colliders).to_float32_array()
	for off in range(0, _data.size() - RECORD + 1, RECORD):
		var key := Vector2i(floori(_data[off + 10] / cell_size), floori(_data[off + 12] / cell_size))
		if not _cells.has(key):
			_cells[key] = PackedInt32Array()
		_cells[key].append(off)


func count() -> int:
	return _data.size() / RECORD


func _physics_process(_delta: float) -> void:
	if Game.player == null or _cells.is_empty():
		return
	var p := Game.player.global_position
	var centre := Vector2i(floori(p.x / cell_size), floori(p.z / cell_size))
	var reach := ceili(radius / cell_size)
	var budget := cells_per_frame
	var wanted := {}
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var key := centre + Vector2i(dx, dz)
			if not _cells.has(key):
				continue
			wanted[key] = true
			if not _live.has(key) and budget > 0:
				_live[key] = _build(key)
				budget -= 1
	for key in _live.keys():
		if not wanted.has(key):
			_live[key].queue_free()
			_live.erase(key)


## Builds collision for one cell right away (e.g. after a teleport).
func build_around(pos: Vector3) -> void:
	var key := Vector2i(floori(pos.x / cell_size), floori(pos.z / cell_size))
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var k := key + Vector2i(dx, dz)
			if _cells.has(k) and not _live.has(k):
				_live[k] = _build(k)


func _build(key: Vector2i) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Props_%d_%d" % [key.x, key.y]
	add_child(body)
	for off in _cells[key]:
		var id := int(_data[off])
		var shape := _shape(id)
		if shape == null:
			continue
		var xf := Transform3D(
			Basis(Vector3(_data[off + 1], _data[off + 2], _data[off + 3]),
				Vector3(_data[off + 4], _data[off + 5], _data[off + 6]),
				Vector3(_data[off + 7], _data[off + 8], _data[off + 9])),
			Vector3(_data[off + 10], _data[off + 11], _data[off + 12]))
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = xf
		body.add_child(cs)
	return body


## A convex hull of the model's LOD2 (simple and stable), shared by all instances.
func _shape(id: int) -> Shape3D:
	if _shapes.has(id):
		return _shapes[id]
	var shape: Shape3D = null
	if id >= 0 and id < C.SPECIES.size():
		var inst: Node = load(C.SPECIES[id]["scene"]).instantiate()
		var meshes := inst.find_children("*LOD2", "MeshInstance3D", true, false)
		if meshes.is_empty():
			meshes = inst.find_children("*LOD*", "MeshInstance3D", true, false)
		if not meshes.is_empty():
			shape = (meshes[0] as MeshInstance3D).mesh.create_convex_shape(true, true)
		inst.free()
	_shapes[id] = shape
	return shape
