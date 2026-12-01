@tool
extends DirectionalLight3D
## Points this sun where we want it in the sky and rotates the photographed sky so the
## sun in the photo sits in the same place. Mauritius is in the southern hemisphere,
## so the sun is in the north for most of the day.

## Where the sun is in the HDRI image (0..1, found with its brightest pixel).
@export var panorama_sun_uv := Vector2(0.5969, 0.3423)
## Compass direction of the sun: 0 = north, 90 = east, 270 = west.
@export_range(0.0, 360.0) var azimuth_deg := 315.0:
	set(v):
		azimuth_deg = v
		_apply()
@export var sky_material: ShaderMaterial


func _ready() -> void:
	_apply()


## Elevation comes from the photo, so the light matches the clouds and haze.
func elevation_deg() -> float:
	return 90.0 - panorama_sun_uv.y * 180.0


func _apply() -> void:
	if not is_inside_tree():
		return
	var az := deg_to_rad(azimuth_deg)
	var el := deg_to_rad(elevation_deg())
	var to_sun := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	global_basis = Basis.looking_at(-to_sun, Vector3.UP if absf(to_sun.y) < 0.99 else Vector3.FORWARD)
	if sky_material:
		# Shader longitude for direction d is atan2(d.x, -d.z) / TAU + 0.5 + yaw / TAU.
		var yaw := (panorama_sun_uv.x - 0.5) * TAU - az
		sky_material.set_shader_parameter("yaw", yaw)
