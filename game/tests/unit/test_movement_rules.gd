extends GutTest

func test_no_input_no_speed() -> void:
	assert_eq(MovementRules.target_speed(0.0, false, false), 0.0)

func test_full_stick_jogs_by_default() -> void:
	assert_eq(MovementRules.target_speed(1.0, false, false), MovementRules.JOG_SPEED)

func test_light_stick_walks() -> void:
	assert_eq(MovementRules.target_speed(0.3, false, false), MovementRules.WALK_SPEED)

func test_walk_key_walks() -> void:
	assert_eq(MovementRules.target_speed(1.0, false, true), MovementRules.WALK_SPEED)

func test_sprint_is_fastest_and_wins_over_walk() -> void:
	assert_eq(MovementRules.target_speed(1.0, true, true), MovementRules.SPRINT_SPEED)
	assert_gt(MovementRules.SPRINT_SPEED, MovementRules.JOG_SPEED)
	assert_gt(MovementRules.JOG_SPEED, MovementRules.WALK_SPEED)

func test_max_slope_is_about_45_degrees() -> void:
	assert_almost_eq(rad_to_deg(MovementRules.MAX_SLOPE), 45.0, 1.5)
