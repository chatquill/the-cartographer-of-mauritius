extends GutTest

var tracker: SketchTracker

func before_each() -> void:
	tracker = SketchTracker.new()

func test_needs_three_seconds() -> void:
	assert_eq(tracker.update(2.9, &"dodo", true), &"")
	assert_almost_eq(tracker.progress(), 2.9 / 3.0, 0.001)
	assert_eq(tracker.update(0.2, &"dodo", true), &"dodo")

func test_release_resets() -> void:
	tracker.update(2.0, &"dodo", true)
	tracker.update(0.1, &"dodo", false)
	assert_eq(tracker.progress(), 0.0)
	assert_eq(tracker.update(2.0, &"dodo", true), &"")

func test_changing_target_resets() -> void:
	tracker.update(2.5, &"dodo", true)
	assert_eq(tracker.update(1.0, &"lion_mountain", true), &"")
	assert_almost_eq(tracker.progress(), 1.0 / 3.0, 0.001)

func test_no_target_no_progress() -> void:
	assert_eq(tracker.update(5.0, &"", true), &"")
	assert_eq(tracker.progress(), 0.0)

func test_completes_once_until_released() -> void:
	tracker.update(3.1, &"dodo", true)
	assert_eq(tracker.update(1.0, &"dodo", true), &"")
	tracker.update(0.1, &"dodo", false)
	assert_eq(tracker.update(3.1, &"dodo", true), &"dodo")
