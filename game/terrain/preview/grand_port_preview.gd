extends Node3D
## Look at the Grand Port slice on its own: sun, sky and a camera over the bay.
## Screenshot mode: godot --path game res://terrain/preview/grand_port_preview.tscn -- --screenshot=<png path>

const SLICE := preload("res://terrain/grand_port.tscn")
const FRAMES_BEFORE_SHOT := 240

# Camera: above the bay near Mahebourg, looking north-west at Lion Mountain.
@export var camera_latlon := Vector2(-20.402, 57.728)
@export var camera_height := 260.0
@export var target_latlon := Vector2(-20.360, 57.700)

var _shot_path := ""
var _frames := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			_shot_path = a.trim_prefix("--screenshot=")
	var slice: TerrainSlice = SLICE.instantiate()
	add_child(slice)
	_add_environment()
	var cam := Camera3D.new()
	cam.far = 40000.0
	cam.fov = 60.0
	add_child(cam)
	var from := GeoCoords.latlon_to_world(camera_latlon.x, camera_latlon.y, camera_height)
	var to := slice.latlon_to_ground(target_latlon.x, target_latlon.y)
	cam.look_at_from_position(from, to + Vector3(0, 120, 0))
	cam.make_current()


func _process(_delta: float) -> void:
	if _shot_path.is_empty():
		return
	_frames += 1
	if _frames == FRAMES_BEFORE_SHOT:
		var img := get_viewport().get_texture().get_image()
		var err := img.save_png(_shot_path)
		print("screenshot %s: %s" % [_shot_path, error_string(err)])
		get_tree().quit(0 if err == OK else 1)


func _add_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -140, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 3000.0
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.00004
	env.fog_aerial_perspective = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
