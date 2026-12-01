extends GutTest

var tracker: FallTracker

func before_each() -> void:
	tracker = FallTracker.new()

func test_no_drop_while_grounded() -> void:
	assert_eq(tracker.update(true, 10.0, false), 0.0)
	assert_eq(tracker.update(true, 9.0, false), 0.0)

func test_measures_from_highest_point_in_air() -> void:
	tracker.update(true, 10.0, false)
	tracker.update(false, 11.0, false) # jump up
	tracker.update(false, 5.0, false)
	var drop := tracker.update(true, 0.0, false)
	assert_eq(drop, 11.0)

func test_only_reports_on_landing_frame() -> void:
	tracker.update(false, 20.0, false)
	tracker.update(true, 0.0, false)
	assert_eq(tracker.update(true, 0.0, false), 0.0)

func test_landing_in_water_is_safe() -> void:
	tracker.update(false, 30.0, false)
	assert_eq(tracker.update(false, -1.0, true), 0.0)
	assert_eq(tracker.update(true, -2.0, false), 0.0)

func test_reset_forgets_peak() -> void:
	tracker.update(false, 50.0, false)
	tracker.reset()
	assert_eq(tracker.update(true, 0.0, false), 0.0)
