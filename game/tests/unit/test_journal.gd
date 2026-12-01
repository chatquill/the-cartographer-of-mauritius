extends GutTest

var journal: Journal

func before_each() -> void:
	journal = Journal.new()

func test_add_entry_once() -> void:
	watch_signals(journal)
	assert_true(journal.add_entry(&"dodo", Journal.Kind.CREATURE))
	assert_false(journal.add_entry(&"dodo", Journal.Kind.CREATURE))
	assert_true(journal.has_entry(&"dodo"))
	assert_signal_emit_count(journal, "entry_added", 1)

func test_counts_by_kind() -> void:
	journal.add_entry(&"dodo", Journal.Kind.CREATURE)
	journal.add_entry(&"lion_mountain", Journal.Kind.LANDMARK)
	assert_eq(journal.count(Journal.Kind.CREATURE), 1)
	assert_eq(journal.count(Journal.Kind.LANDMARK), 1)

func test_tools() -> void:
	assert_true(journal.has_tool(&"journal"))
	assert_true(journal.has_tool(&"compass"))
	journal.add_tool(&"spyglass")
	journal.add_tool(&"spyglass")
	assert_true(journal.has_tool(&"spyglass"))
	assert_eq(journal.tools.size(), 3)

func test_travel_points() -> void:
	journal.unlock_travel_point(&"camp")
	journal.unlock_travel_point(&"camp")
	assert_eq(journal.travel_points.size(), 1)
	assert_true(journal.travel_points.has(&"camp"))

func test_dict_round_trip() -> void:
	journal.add_entry(&"dodo", Journal.Kind.CREATURE)
	journal.add_entry(&"lion_mountain", Journal.Kind.LANDMARK)
	journal.add_tool(&"spyglass")
	journal.unlock_travel_point(&"camp")
	var copy := Journal.new()
	copy.from_dict(journal.to_dict())
	assert_true(copy.has_entry(&"dodo"))
	assert_eq(copy.count(Journal.Kind.LANDMARK), 1)
	assert_true(copy.has_tool(&"spyglass"))
	assert_true(copy.travel_points.has(&"camp"))

func test_from_dict_tolerates_missing_keys() -> void:
	journal.add_entry(&"dodo", Journal.Kind.CREATURE)
	journal.from_dict({})
	assert_eq(journal.count(Journal.Kind.CREATURE), 0)
	assert_true(journal.has_tool(&"journal"))

func test_from_dict_tolerates_wrong_shapes() -> void:
	journal.from_dict({"entries": [1, 2], "tools": [7, "spyglass"], "travel_points": "camp"})
	assert_eq(journal.count(Journal.Kind.CREATURE), 0)
	assert_true(journal.has_tool(&"spyglass"))
	assert_true(journal.has_tool(&"7"))
	assert_eq(journal.travel_points.size(), 0)
