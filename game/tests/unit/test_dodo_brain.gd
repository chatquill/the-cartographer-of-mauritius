extends GutTest

var brain: DodoBrain
var rng: RandomNumberGenerator
const FAR := Vector2(1000, 1000)

func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 7
	var zone := AllowedZone.new(PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 40), Vector2(0, 40)]))
	brain = DodoBrain.new(zone, rng)

func test_starts_wandering_with_target_inside_zone() -> void:
	brain.tick(0.1, Vector2(20, 20), FAR)
	assert_eq(brain.state, DodoBrain.State.WANDER)
	assert_true(brain.zone.contains(brain.target))

func test_approaches_nearby_player() -> void:
	brain.tick(0.1, Vector2(20, 20), Vector2(25, 20))
	assert_eq(brain.state, DodoBrain.State.APPROACH)
	assert_eq(brain.target, Vector2(25, 20))

func test_stops_short_of_player() -> void:
	brain.tick(0.1, Vector2(20, 20), Vector2(21, 20))
	assert_eq(brain.state, DodoBrain.State.APPROACH)
	assert_false(brain.wants_to_move(Vector2(20, 20)))

func test_approach_target_stays_inside_zone() -> void:
	brain.tick(0.1, Vector2(38, 20), Vector2(45, 20))
	assert_eq(brain.state, DodoBrain.State.APPROACH)
	assert_true(brain.zone.contains(brain.target))

func test_loses_interest_after_a_while() -> void:
	for i in 200:
		brain.tick(0.1, Vector2(20, 20), Vector2(23, 20))
	assert_ne(brain.state, DodoBrain.State.APPROACH)

func test_rests_after_reaching_wander_target_sometimes() -> void:
	var rested := false
	for i in 50:
		brain.tick(0.1, Vector2(20, 20), FAR)
		brain.tick(0.1, brain.target, FAR) # arrive
		if brain.state == DodoBrain.State.REST:
			rested = true
			break
	assert_true(rested)

func test_rest_ends_and_wanders_again() -> void:
	brain.force_state(DodoBrain.State.REST)
	assert_false(brain.wants_to_move(Vector2(20, 20)))
	for i in 120:
		brain.tick(0.1, Vector2(20, 20), FAR)
	assert_eq(brain.state, DodoBrain.State.WANDER)

func test_resting_dodo_still_notices_player() -> void:
	brain.force_state(DodoBrain.State.REST)
	brain.tick(0.1, Vector2(20, 20), Vector2(24, 20))
	assert_eq(brain.state, DodoBrain.State.APPROACH)

func test_outside_zone_heads_back_in() -> void:
	brain.tick(0.1, Vector2(60, 20), FAR)
	assert_true(brain.zone.contains(brain.target))

func test_state_name() -> void:
	assert_eq(brain.state_name(), "wander")

func test_hurries_when_approaching() -> void:
	var wander_speed := brain.speed()
	brain.tick(0.1, Vector2(20, 20), Vector2(25, 20))
	assert_gt(brain.speed(), wander_speed)

func test_giving_up_rests_and_ignores_player_for_a_while() -> void:
	brain.tick(0.1, Vector2(20, 20), Vector2(25, 20))
	brain.give_up()
	assert_eq(brain.state, DodoBrain.State.REST)
	brain.tick(0.1, Vector2(20, 20), Vector2(25, 20))
	assert_eq(brain.state, DodoBrain.State.REST)
