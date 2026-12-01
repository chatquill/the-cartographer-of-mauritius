extends GutTest
## Loads the real Grand Port level (Terrain3D) and checks placement and world rules.

const LEVEL := preload("res://levels/grand_port.tscn")
const SAVE := "user://integration_grand_port_save.json"
const LION := Vector2(-20.36115, 57.72528)  # data/peaks.json lion_mountain (OSM)

var level: Node3D
var player: CharacterBody3D


func before_all() -> void:
	Game.save_path = SAVE
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	level = LEVEL.instantiate()
	add_child(level)
	player = level.get_node("Player")
	await wait_physics_frames(30)


func after_all() -> void:
	level.queue_free()
	await wait_physics_frames(2)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = SaveGame.DEFAULT_PATH


func test_player_starts_on_the_terrain3d_ground_at_the_camp() -> void:
	assert_true(player.is_on_floor())
	var ground: float = level.ground_height(player.global_position.x, player.global_position.z)
	assert_almost_eq(player.global_position.y, ground, 0.6)
	var camp: Vector3 = Game.travel_positions[&"grand_port_camp"]
	assert_lt(player.global_position.distance_to(camp), 60.0)


func test_map_covers_the_real_slice() -> void:
	var mask := Game.reveal.mask
	assert_eq(mask.bounds, Rect2(12288, 8192, 12288, 16384))
	assert_eq(mask.width, 768)
	assert_eq(mask.height, 1024)
	assert_eq(Game.reveal.cell_count(), 3)
	assert_eq(Game.progress_text(), "Map 0% — 1 region left")


func test_survey_point_sits_on_lion_mountain() -> void:
	var cairn: Node3D = level.get_node("SurveyPoint")
	var expected := GeoCoords.latlon_to_world(LION.x, LION.y)
	assert_almost_eq(cairn.global_position.x, expected.x, 0.5)
	assert_almost_eq(cairn.global_position.z, expected.z, 0.5)
	assert_gt(cairn.global_position.y, 350.0)


func test_dodo_lives_at_mare_aux_songes_above_ground() -> void:
	var dodo: Node3D = level.get_node("Dodo")
	var songes := GeoCoords.latlon_to_world(-20.447, 57.696)
	assert_lt(Vector2(dodo.global_position.x, dodo.global_position.z).distance_to(Vector2(songes.x, songes.z)), 130.0)
	assert_gt(dodo.global_position.y, 0.0)


func test_open_sea_is_off_limits_but_the_bay_is_not() -> void:
	assert_true(level.is_open_sea(24560, 16000))       # at the slice edge
	assert_true(level.is_open_sea(30000, 12600))       # off the map
	assert_false(level.is_open_sea(20600, 12614))      # shallows by the camp
	assert_false(level.is_open_sea(23000, 12600))      # lagoon, about 3 m deep


func test_sea_inside_cells_does_not_count_for_walking() -> void:
	# Standing on the shore reveals sea too, but only land pixels count toward 70%.
	var before := Game.reveal.walked_fraction(&"gp_lion_mountain")
	Game.reveal.update_player_position(Vector2(20480, 12450))
	assert_gt(Game.reveal.walked_fraction(&"gp_lion_mountain"), before)
	assert_lt(Game.reveal.walked_fraction(&"gp_lion_mountain"), 0.7)


func _drop_from(height: float) -> void:
	var p := Vector2(17240, 11774)  # a ~33 degree slope below Lion Mountain
	var ground: float = level.ground_height(p.x, p.y)
	player.health.restore_full()
	player.teleport(Vector3(p.x, ground + height, p.y))


func test_twelve_metre_drop_on_real_ground_hurts_but_does_not_kill() -> void:
	_drop_from(12.0)
	await wait_seconds(4.0)
	assert_lt(player.health.current, PlayerHealth.MAX_HEALTH)
	assert_gt(player.health.current, 0.0)
	var ground: float = level.ground_height(player.global_position.x, player.global_position.z)
	assert_almost_eq(player.global_position.y, ground, 1.0)


func test_forty_metre_drop_wakes_the_player_at_camp() -> void:
	_drop_from(40.0)
	await wait_seconds(9.0)
	var camp: Vector3 = Game.travel_positions[&"grand_port_camp"]
	assert_lt(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(camp.x, camp.z)), 2.0)
	assert_eq(player.health.current, PlayerHealth.MAX_HEALTH)
