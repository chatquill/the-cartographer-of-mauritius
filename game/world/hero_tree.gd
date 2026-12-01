class_name HeroTree
extends Node3D
## A rare giant (strangler-fig style): arching roots lift the trunk HERO_LIFT metres off the
## ground, leaving a hollow the player can walk into. Roots have exact (trimesh) collision.
## Canopy is the jungle canopy tree, scaled up, standing on the root plate.

const ROOTS := "res://assets/plants/hero_roots/hero_roots.gltf"
const CANOPY := "res://assets/plants/jacaranda/jacaranda.gltf"  # no buttress fins: the roots replace them
const HERO_LIFT := 3.3      # must match tools/assets/build_procedural.py
const CANOPY_SCALE := 1.45
## LOD far distances for the parts (matching the instancer's feel).
const ROOT_LODS := [60.0, 250.0, 900.0]
const CANOPY_LODS := [40.0, 120.0, 400.0, 1600.0]
const TRUNK_RADIUS := 1.0

static var _roots_scene: PackedScene
static var _canopy_scene: PackedScene
static var _root_shape: Shape3D


func _ready() -> void:
	if _roots_scene == null:
		_roots_scene = load(ROOTS)
		_canopy_scene = load(CANOPY)
	var roots := _add_lods(_roots_scene, ROOT_LODS, Vector3.ZERO, 1.0)
	var canopy := _add_lods(_canopy_scene, CANOPY_LODS, Vector3(0, HERO_LIFT, 0), CANOPY_SCALE)
	_add_collision(roots)
	add_to_group(&"hero_tree")
	canopy.name = "Canopy"


## Instantiates a model whose meshes are named ...LOD0..n and gives each a distance range.
func _add_lods(scene: PackedScene, ranges: Array, offset: Vector3, s: float) -> Node3D:
	var inst: Node3D = scene.instantiate()
	inst.position = offset
	inst.scale = Vector3.ONE * s
	add_child(inst)
	for mi: MeshInstance3D in inst.find_children("*LOD*", "MeshInstance3D", true, false):
		var lod := int(String(mi.name).substr(String(mi.name).rfind("LOD") + 3))
		mi.visibility_range_begin = 0.0 if lod == 0 else ranges[lod - 1] / s
		mi.visibility_range_end = ranges[mini(lod, ranges.size() - 1)] / s
		if lod > 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst


func _add_collision(roots: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	add_child(body)
	if _root_shape == null:
		var lod0 := roots.find_children("*LOD0", "MeshInstance3D", true, false)
		if not lod0.is_empty():
			_root_shape = (lod0[0] as MeshInstance3D).mesh.create_trimesh_shape()
	if _root_shape:
		var cs := CollisionShape3D.new()
		cs.shape = _root_shape
		body.add_child(cs)
	var trunk := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = TRUNK_RADIUS * CANOPY_SCALE * 0.8
	cyl.height = 12.0
	trunk.shape = cyl
	trunk.position = Vector3(0, HERO_LIFT + 6.0, 0)
	body.add_child(trunk)
