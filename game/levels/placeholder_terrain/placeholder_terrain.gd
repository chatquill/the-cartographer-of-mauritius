extends Node3D
## Stand-in terrain for the test island, built from PlaceholderHeights at startup.
##
## Terrain contract (any terrain scene dropped into a level's `terrain_scene`):
##  - must have collision the player can stand on;
##  - may offer `get_height(x, z) -> float` (used for the parchment map shading);
##  - may offer `get_map_bounds() -> Rect2` (world x/z rectangle the map covers).

const SPACING := 4.0
const SAND := Color(0.86, 0.79, 0.6)
const GRASS := Color(0.36, 0.52, 0.22)
const FOREST := Color(0.2, 0.36, 0.16)
const ROCK := Color(0.38, 0.34, 0.3)
const SEABED := Color(0.62, 0.6, 0.48)
const BEACH_TOP := 2.5
const STEEP_NORMAL_Y := 0.78


func _ready() -> void:
	var mesh := _build_mesh()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


func get_height(x: float, z: float) -> float:
	return PlaceholderHeights.height(x, z)


func get_map_bounds() -> Rect2:
	return PlaceholderHeights.BOUNDS


func _build_mesh() -> ArrayMesh:
	var b := PlaceholderHeights.BOUNDS
	var n := int(b.size.x / SPACING) + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = PlaceholderHeights.height(b.position.x + i * SPACING, b.position.y + j * SPACING)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	for j in n:
		for i in n:
			var k := j * n + i
			var h := heights[k]
			var hl := heights[j * n + maxi(i - 1, 0)]
			var hr := heights[j * n + mini(i + 1, n - 1)]
			var hd := heights[maxi(j - 1, 0) * n + i]
			var hu := heights[mini(j + 1, n - 1) * n + i]
			var normal := Vector3(hl - hr, 2.0 * SPACING, hd - hu).normalized()
			verts[k] = Vector3(b.position.x + i * SPACING, h, b.position.y + j * SPACING)
			normals[k] = normal
			colors[k] = _color_for(h, normal, verts[k])
	var indices := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			indices.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _color_for(h: float, normal: Vector3, v: Vector3) -> Color:
	if h < -0.5:
		return SEABED.darkened(clampf(-h / 15.0, 0.0, 0.5))
	if normal.y < STEEP_NORMAL_Y:
		return ROCK
	if h < BEACH_TOP:
		return SAND
	var patch := 0.5 + 0.5 * sin(v.x / 23.0 + cos(v.z / 31.0) * 2.0)
	return GRASS.lerp(FOREST, clampf(patch + (h - 20.0) / 60.0, 0.0, 1.0))
