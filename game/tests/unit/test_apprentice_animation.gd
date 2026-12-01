extends GutTest


func test_standing_still_is_idle() -> void:
	assert_eq(ApprenticeAnimation.choose(0.0, false), ApprenticeAnimation.IDLE)


func test_drifting_slowly_stays_idle() -> void:
	assert_eq(ApprenticeAnimation.choose(ApprenticeAnimation.MOVE_THRESHOLD * 0.5, false), ApprenticeAnimation.IDLE)


func test_walk_speed_walks() -> void:
	assert_eq(ApprenticeAnimation.choose(MovementRules.WALK_SPEED, false), ApprenticeAnimation.WALK)


func test_jog_and_sprint_run() -> void:
	assert_eq(ApprenticeAnimation.choose(MovementRules.JOG_SPEED, false), ApprenticeAnimation.RUN)
	assert_eq(ApprenticeAnimation.choose(MovementRules.SPRINT_SPEED, false), ApprenticeAnimation.RUN)


func test_sketching_wins_over_movement() -> void:
	assert_eq(ApprenticeAnimation.choose(0.0, true), ApprenticeAnimation.SKETCH)
	assert_eq(ApprenticeAnimation.choose(MovementRules.JOG_SPEED, true), ApprenticeAnimation.SKETCH)


func test_walk_plays_at_authored_rate_at_walk_speed() -> void:
	assert_almost_eq(ApprenticeAnimation.playback_speed(ApprenticeAnimation.WALK, MovementRules.WALK_SPEED), 1.0, 0.001)


func test_run_plays_at_authored_rate_at_jog_speed() -> void:
	assert_almost_eq(ApprenticeAnimation.playback_speed(ApprenticeAnimation.RUN, MovementRules.JOG_SPEED), 1.0, 0.001)


func test_sprint_speeds_up_run_but_is_capped() -> void:
	var sprint := ApprenticeAnimation.playback_speed(ApprenticeAnimation.RUN, MovementRules.SPRINT_SPEED)
	assert_gt(sprint, 1.0)
	assert_lte(sprint, ApprenticeAnimation.MAX_PLAYBACK)


func test_slow_walk_never_freezes() -> void:
	assert_gte(ApprenticeAnimation.playback_speed(ApprenticeAnimation.WALK, ApprenticeAnimation.MOVE_THRESHOLD), ApprenticeAnimation.MIN_PLAYBACK)


func test_idle_and_sketch_play_at_normal_rate() -> void:
	assert_eq(ApprenticeAnimation.playback_speed(ApprenticeAnimation.IDLE, 3.0), 1.0)
	assert_eq(ApprenticeAnimation.playback_speed(ApprenticeAnimation.SKETCH, 3.0), 1.0)
