extends GutTest
## Chart features from data/*.json, and the Dutch-names setting.

const BIG := Rect2(-100000, -100000, 200000, 200000)

var _peaks := [
	{"id": "lion_mountain", "name": "Lion Mountain", "lat": -20.3678, "lon": 57.7255, "height_m": 490},
	{"id": "no_position", "name": "Nowhere Peak", "lat": null, "lon": null, "height_m": 100},
]
var _landmarks := [
	{"id": "blue_bay", "name": "Blue Bay", "kind": "bay", "lat": -20.4468, "lon": 57.71229, "natural_in_1598": true},
	{"id": "dam", "name": "Some Reservoir", "kind": "reservoir", "lat": -20.38, "lon": 57.45, "natural_in_1598": false},
	{"id": "fall", "name": "Old Falls", "dutch_name": "Oude Val", "kind": "waterfall", "lat": -20.44, "lon": 57.38, "natural_in_1598": true},
	{"id": "river", "name": "Long River", "kind": "river", "lat": null, "lon": null, "natural_in_1598": true},
]


func test_features_skip_records_without_position_and_modern_ones() -> void:
	var ids := {}
	for f in ChartData.features_from(_peaks, _landmarks, BIG):
		ids[f.id] = f
	assert_true(ids.has(&"lion_mountain"))
	assert_true(ids.has(&"blue_bay"))
	assert_true(ids.has(&"fall"))
	assert_false(ids.has(&"no_position"))
	assert_false(ids.has(&"dam"), "modern reservoirs are not on a 1598 chart")
	assert_false(ids.has(&"river"))


func test_features_convert_lat_lon_to_world() -> void:
	var f: ChartFeature = ChartData.features_from(_peaks, [], BIG)[0]
	var expected := GeoCoords.latlon_to_world(-20.3678, 57.7255)
	assert_almost_eq(f.world, Vector2(expected.x, expected.z), Vector2(0.5, 0.5))
	assert_eq(f.kind, &"peak")
	assert_eq(f.height_m, 490.0)


func test_features_outside_bounds_are_dropped() -> void:
	var lion := GeoCoords.latlon_to_world(-20.3678, 57.7255)
	var small := Rect2(lion.x - 100, lion.z - 100, 200, 200)
	var feats := ChartData.features_from(_peaks, _landmarks, small)
	assert_eq(feats.size(), 1)
	assert_eq(feats[0].id, &"lion_mountain")


func test_modern_water_points_are_the_reservoirs() -> void:
	var pts := ChartData.modern_water_points(_landmarks, BIG)
	assert_eq(pts.size(), 1)
	var dam := GeoCoords.latlon_to_world(-20.38, 57.45)
	assert_almost_eq(pts[0], Vector2(dam.x, dam.z), Vector2(0.5, 0.5))


func test_peaks_outrank_bays_and_higher_peaks_outrank_lower() -> void:
	var feats := ChartData.features_from([
		{"id": "a", "name": "A", "lat": -20.3, "lon": 57.5, "height_m": 800},
		{"id": "b", "name": "B", "lat": -20.31, "lon": 57.5, "height_m": 300},
	], [_landmarks[0]], BIG)
	var by_id := {}
	for f in feats:
		by_id[f.id] = f
	assert_gt(by_id[&"a"].priority, by_id[&"b"].priority)
	assert_gt(by_id[&"b"].priority, by_id[&"blue_bay"].priority)


func test_bundled_data_files_load() -> void:
	var feats := ChartData.load_features(BIG)
	assert_gt(feats.size(), 100, "61 peaks and most landmarks have positions")
	for f in feats:
		assert_ne(f.name, "", "every feature has a name from the data")
		assert_ne(f.kind, &"reservoir")


func test_bundled_data_matches_repo_data() -> void:
	# game/map/data is a copy of data/ so exported builds have it. Keep them identical.
	var repo := ProjectSettings.globalize_path("res://").path_join("../data")
	if not DirAccess.dir_exists_absolute(repo):
		pass_test("repo data folder not present (exported build)")
		return
	for f in ["peaks.json", "landmarks.json"]:
		var a := FileAccess.get_file_as_bytes(repo.path_join(f))
		var b := FileAccess.get_file_as_bytes("res://map/data/".path_join(f))
		assert_eq(a.size(), b.size(), "%s copy is stale: copy data/%s to game/map/data/" % [f, f])
		assert_true(a == b, "%s copy differs from data/" % f)


# --- MapNames ---

func _fall() -> ChartFeature:
	for f in ChartData.features_from([], _landmarks, BIG):
		if f.id == &"fall":
			return f
	return null


func test_names_default_to_modern() -> void:
	var names := MapNames.new()
	assert_false(names.use_dutch)
	assert_eq(names.display_name(_fall()), "Old Falls")


func test_dutch_names_used_only_when_on_and_present() -> void:
	var names := MapNames.new()
	names.use_dutch = true
	assert_eq(names.display_name(_fall()), "Oude Val")
	var bay: ChartFeature = ChartData.features_from([], [_landmarks[0]], BIG)[0]
	assert_eq(names.display_name(bay), "Blue Bay", "no Dutch name in the data: keep the modern one")


func test_dutch_setting_persists() -> void:
	var path := "user://test_map_settings.cfg"
	var names := MapNames.new()
	names.use_dutch = true
	assert_eq(names.save_setting(path), OK)
	var again := MapNames.new()
	again.load_setting(path)
	assert_true(again.use_dutch)
	DirAccess.remove_absolute(path)


func test_missing_settings_file_keeps_default() -> void:
	var names := MapNames.new()
	names.load_setting("user://does_not_exist_map.cfg")
	assert_false(names.use_dutch)
