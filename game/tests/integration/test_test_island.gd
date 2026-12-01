extends GutTest
## Loads the real test level and checks the systems work together.

const LEVEL := preload("res://levels/test_island.tscn")
const SAVE := "user://integration_test_save.json"

var level: Node3D
var player: CharacterBody3D


func before_each() -> void:
	Game.save_path = SAVE
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	level = LEVEL.instantiate()
	add_child(level)
	player = level.get_node("Player")
	await wait_physics_frames(10)


func after_each() -> void:
	get_tree().paused = false
	level.queue_free()
	await wait_physics_frames(2)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.save_path = SaveGame.DEFAULT_PATH


func _teleport(x: float, z: float) -> void:
	player.teleport(Vector3(x, PlaceholderHeights.height(x, z) + 0.3, z))


func test_player_stands_on_the_terrain() -> void:
	await wait_physics_frames(30)
	assert_true(player.is_on_floor())
	assert_almost_eq(player.global_position.y, PlaceholderHeights.height(14, 300), 0.6)


func test_spawn_area_is_pencilled_on_the_map() -> void:
	assert_eq(Game.reveal.mask.get_state_at(Vector2(14, 300)), RevealMask.PENCIL)
	assert_eq(Game.reveal.mask.get_state_at(Vector2(14, 100)), RevealMask.UNKNOWN)
	assert_eq(Game.progress_text(), "Map 0% — 2 regions left")


func test_camp_is_unlocked_from_the_start() -> void:
	assert_true(Game.journal.travel_points.has(&"test_camp"))


func test_building_the_cairn_surveys_the_north_hills() -> void:
	var cairn: Node3D = level.get_node("SurveyPoint")
	_teleport(cairn.global_position.x + 1.0, cairn.global_position.z)
	await wait_physics_frames(5)
	Game.interact()
	assert_true(Game.reveal.is_surveyed(&"test_north_hills"))
	assert_eq(Game.reveal.mask.get_state_at(Vector2(0, -200)), RevealMask.INK)
	assert_true(Game.journal.travel_points.has(&"test_lookout_cairn"))
	assert_eq(Game.progress_text(), "Map 25% — 1 region left")


func test_sketching_the_dodo_adds_it_to_the_journal() -> void:
	Game.record_sketch(&"dodo")
	assert_true(Game.journal.has_entry(&"dodo"))
	assert_eq(Game.journal.count(Journal.Kind.CREATURE), 1)


func test_dodo_stays_in_its_zone() -> void:
	var dodo := level.get_node("Dodo")
	await wait_physics_frames(240)
	var p := Vector2(dodo.global_position.x, dodo.global_position.z)
	assert_true(dodo.brain.zone.contains(p))
	assert_gt(dodo.global_position.y, 0.0)


func test_lethal_fall_wakes_at_camp_with_nothing_lost() -> void:
	Game.record_sketch(&"dodo")
	player.global_position = Vector3(0, 80, 200)
	player.velocity = Vector3.ZERO
	await wait_seconds(6.0)
	var camp: Vector3 = Game.travel_positions[&"test_camp"]
	assert_lt(player.global_position.distance_to(camp), 3.0)
	assert_eq(player.health.current, PlayerHealth.MAX_HEALTH)
	assert_true(Game.journal.has_entry(&"dodo"))


func test_save_then_load_restores_progress() -> void:
	Game.record_sketch(&"dodo")
	Game.reveal.survey_cell(&"test_south_shore")
	_teleport(40, 200)
	assert_true(Game.save_game())
	level.queue_free()
	await wait_physics_frames(2)
	level = LEVEL.instantiate()
	add_child(level)
	player = level.get_node("Player")
	await wait_physics_frames(5)
	assert_true(Game.journal.has_entry(&"dodo"))
	assert_true(Game.reveal.is_surveyed(&"test_south_shore"))
	assert_almost_eq(player.global_position.x, 40.0, 0.5)
	assert_almost_eq(player.global_position.z, 200.0, 0.5)


func test_falling_out_of_the_world_wakes_at_camp() -> void:
	player.teleport(Vector3(0, -150, 0))
	# 2 s settle hold (no ground below), then the fall, the fade out and back in.
	await wait_seconds(6.0)
	var camp: Vector3 = Game.travel_positions[&"test_camp"]
	assert_lt(Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(camp.x, camp.z)), 1.0)
	assert_gt(player.global_position.y, PlaceholderHeights.height(camp.x, camp.z) - 0.5)
	assert_false(Game.is_control_locked())


func test_controls_are_locked_while_waking() -> void:
	player.global_position = Vector3(0, 80, 200)
	await wait_seconds(4.5)
	assert_true(Game.is_control_locked())
