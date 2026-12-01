extends GutTest

var health: PlayerHealth

func before_each() -> void:
	health = PlayerHealth.new()

func test_starts_full() -> void:
	assert_eq(health.current, 100.0)
	assert_false(health.is_hurt())

func test_fall_under_five_metres_is_safe() -> void:
	assert_eq(PlayerHealth.fall_damage(4.9), 0.0)
	assert_eq(PlayerHealth.fall_damage(0.0), 0.0)

func test_fall_damage_grows_between_five_and_twenty() -> void:
	var d6 := PlayerHealth.fall_damage(6.0)
	var d12 := PlayerHealth.fall_damage(12.0)
	var d20 := PlayerHealth.fall_damage(20.0)
	assert_gt(d6, 0.0)
	assert_gt(d12, d6)
	assert_gt(d20, d12)
	assert_lt(d20, 100.0)

func test_fall_over_twenty_five_is_lethal() -> void:
	assert_eq(PlayerHealth.fall_damage(25.0), 100.0)
	assert_eq(PlayerHealth.fall_damage(80.0), 100.0)

func test_damage_reduces_and_clamps() -> void:
	health.apply_damage(30.0)
	assert_eq(health.current, 70.0)
	health.apply_damage(500.0)
	assert_eq(health.current, 0.0)
	assert_true(health.is_depleted())

func test_zero_damage_does_nothing() -> void:
	health.apply_damage(0.0)
	health.tick(1.0, false)
	assert_eq(health.current, 100.0)

func test_depleted_signal_fires_once() -> void:
	watch_signals(health)
	health.apply_damage(100.0)
	health.apply_damage(10.0)
	assert_signal_emit_count(health, "depleted", 1)

func test_no_healing_before_eight_seconds() -> void:
	health.apply_damage(50.0)
	health.tick(7.9, false)
	assert_eq(health.current, 50.0)

func test_heals_after_delay_and_is_full_in_about_twenty_seconds() -> void:
	health.apply_damage(99.0)
	health.tick(8.0, false)
	health.tick(10.0, false)
	assert_almost_eq(health.current, 51.0, 0.01)
	health.tick(10.0, false)
	assert_eq(health.current, 100.0)

func test_no_healing_once_depleted() -> void:
	health.apply_damage(100.0)
	health.tick(30.0, false)
	assert_eq(health.current, 0.0)

func test_new_damage_restarts_heal_delay() -> void:
	health.apply_damage(20.0)
	health.tick(7.0, false)
	health.apply_damage(10.0)
	health.tick(7.0, false)
	assert_eq(health.current, 70.0)

func test_breath_lasts_thirty_seconds_then_drains_ten_per_second() -> void:
	health.tick(30.0, true)
	assert_eq(health.current, 100.0)
	assert_eq(health.breath, 0.0)
	health.tick(2.0, true)
	assert_almost_eq(health.current, 80.0, 0.01)

func test_breath_refills_on_surface() -> void:
	health.tick(20.0, true)
	health.tick(1.0, false)
	assert_eq(health.breath, PlayerHealth.MAX_BREATH)

func test_rest_heals_fully() -> void:
	health.apply_damage(60.0)
	health.restore_full()
	assert_eq(health.current, 100.0)
	assert_false(health.is_hurt())

func test_revive_resets_and_allows_depleted_again() -> void:
	watch_signals(health)
	health.apply_damage(100.0)
	health.restore_full()
	health.apply_damage(100.0)
	assert_signal_emit_count(health, "depleted", 2)

func test_fraction() -> void:
	health.apply_damage(25.0)
	assert_eq(health.fraction(), 0.75)
