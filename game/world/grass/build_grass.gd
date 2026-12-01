extends SceneTree
## Generates the grass clump used by the ground-cover scatter (our own asset):
## a blade texture (alpha), LOD0/LOD1 meshes of crossed cards, and grass.tscn.
##   godot --headless --path game -s res://world/grass/build_grass.gd

const DIR := "res://world/grass/"
const TEX_W := 256
const TEX_H := 512
const BLADES := 46
const HEIGHT := 0.55
const WIDTH := 0.7


func _init() -> void:
	var tex_path := DIR + "grass_blades.png"
	_blade_image().save_png(ProjectSettings.globalize_path(tex_path))
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR + "grass.gdshader")
	# The texture is imported later by the editor/--import; reference it by path.
	mat.set_shader_parameter("blades", load(tex_path) if ResourceLoader.exists(tex_path) else null)
	ResourceSaver.save(mat, DIR + "grass_material.tres")
	# name, height, width, cards LOD0, rows LOD0
	for v in [["grass_short", 0.32, 0.5, 4, 2], ["grass_tall", 1.15, 0.9, 3, 5]]:
		_save_variant(v[0], v[1], v[2], v[3], v[4])
	quit()


func _save_variant(scene_name: String, height: float, width: float, cards: int, rows: int) -> void:
	var root := Node3D.new()
	root.name = scene_name.to_pascal_case()
	for lod in 2:
		var mi := MeshInstance3D.new()
		mi.name = "%sLOD%d" % [root.name, lod]
		mi.mesh = _clump(cards if lod == 0 else 2, rows if lod == 0 else 1, height, width)
		mi.mesh.surface_set_material(0, load(DIR + "grass_material.tres"))
		root.add_child(mi)
		mi.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	print("saved %s: %s" % [scene_name, error_string(ResourceSaver.save(packed, DIR + scene_name + ".tscn"))])
	root.free()


## Crossed vertical cards; each card has `rows` segments so the wind can bend it.
func _clump(cards: int, rows: int, height: float = HEIGHT, width: float = WIDTH) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cards:
		var a := PI * c / cards + 0.3
		var dir := Vector3(cos(a), 0.0, sin(a)) * width * 0.5
		for r in rows:
			var v0 := float(r) / rows
			var v1 := float(r + 1) / rows
			var p := [
				-dir + Vector3.UP * height * v0, dir + Vector3.UP * height * v0,
				dir + Vector3.UP * height * v1, -dir + Vector3.UP * height * v1,
			]
			var uv := [Vector2(0, 1 - v0), Vector2(1, 1 - v0), Vector2(1, 1 - v1), Vector2(0, 1 - v1)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(uv[k])
				st.add_vertex(p[k])
	return st.commit()


## Tapered, slightly curved blades in mixed greens with some dry tips.
func _blade_image() -> Image:
	var img := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.4, 0.2, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1598
	for b in BLADES:
		var base_x := rng.randf_range(0.08, 0.92) * TEX_W
		var height := rng.randf_range(0.45, 1.0) * TEX_H
		var lean := rng.randf_range(-0.35, 0.35) * TEX_W
		var width := rng.randf_range(3.0, 7.0)
		var green := Color(rng.randf_range(0.38, 0.55), rng.randf_range(0.58, 0.75), rng.randf_range(0.2, 0.32))
		var dry := Color(0.78, 0.72, 0.45)
		for y in int(height):
			var t := y / height
			var cx := base_x + lean * t * t
			var w := width * (1.0 - t * 0.9)
			var col := green.lerp(dry, clampf((t - 0.7) * 2.0, 0.0, 1.0) * rng.randf_range(0.0, 0.8) if t > 0.7 else 0.0)
			col = col.darkened(0.2 * (1.0 - t))
			for x in range(int(cx - w), int(cx + w) + 1):
				if x >= 0 and x < TEX_W:
					var py := TEX_H - 1 - y
					img.set_pixel(x, py, Color(col, 1.0))
	return img
