extends GutTest

const C := preload("res://terrain/vegetation_catalog.gd")


func _names(ground, height: float, slope: float, layer: String) -> Dictionary:
	var seen := {}
	for i in 200:
		var idx := C.pick_species(ground, height, slope, i / 200.0, layer)
		if idx >= 0:
			var n: String = C.SPECIES[idx]["name"]
			seen[n] = seen.get(n, 0) + 1
	return seen


func test_ground_types_follow_painted_texture() -> void:
	assert_eq(C.ground_of(C.TEX_LEAF_LITTER, 40.0), C.Ground.FOREST)
	assert_eq(C.ground_of(C.TEX_GRASS, 40.0), C.Ground.OPEN)
	assert_eq(C.ground_of(C.TEX_SAND, 1.0), C.Ground.SHORE)
	assert_eq(C.ground_of(C.TEX_ROCK, 300.0), C.Ground.ROCK)
	assert_eq(C.ground_of(C.TEX_MUD, 5.0), C.Ground.WET)


func test_nothing_grows_in_the_sea() -> void:
	assert_eq(C.ground_of(C.TEX_SAND, -2.0), C.Ground.NONE)
	assert_eq(C.pick_species(C.Ground.NONE, 10.0, 5.0, 0.5, "tree"), -1)


func test_forest_is_denser_than_open_ground() -> void:
	var d: Dictionary = C.LAYERS["tree"]["density"]
	assert_gt(d[C.Ground.FOREST], d[C.Ground.OPEN])


func test_lowland_forest_mixes_at_least_four_tree_species() -> void:
	assert_gte(_names(C.Ground.FOREST, 60.0, 5.0, "tree").size(), 4)


func test_shore_is_mostly_palms_and_pandanus() -> void:
	var seen := _names(C.Ground.SHORE, 2.0, 3.0, "tree")
	var coastal: int = seen.get("palm_latanier", 0) + seen.get("vacoas_pandanus", 0)
	assert_gt(coastal, 120)


func test_wet_ground_favours_pandanus() -> void:
	var seen := _names(C.Ground.WET, 6.0, 3.0, "tree")
	assert_true(seen.has("vacoas_pandanus"))


func test_tree_ferns_only_in_the_uplands() -> void:
	assert_false(_names(C.Ground.FOREST, 60.0, 5.0, "tree").has("tree_fern"))
	assert_true(_names(C.Ground.FOREST, 400.0, 5.0, "tree").has("tree_fern"))


func test_steep_slopes_exclude_big_trees() -> void:
	var seen := _names(C.Ground.FOREST, 100.0, 36.0, "tree")
	assert_false(seen.has("canopy_tambalacoque"))
	assert_false(seen.has("canopy_tambalacoque_jungle"))
	assert_eq(C.pick_species(C.Ground.FOREST, 100.0, 60.0, 0.5, "tree"), -1)


func test_canopy_trees_are_15_to_25_metres() -> void:
	for s in C.SPECIES:
		if String(s["name"]).begins_with("canopy_"):
			assert_gte(C.MODEL_HEIGHT * s["scale"].x, 15.0)
			assert_lte(C.MODEL_HEIGHT * s["scale"].y, 25.0)


func test_understorey_is_its_own_layer() -> void:
	var seen := _names(C.Ground.FOREST, 60.0, 5.0, "shrub")
	assert_false(seen.is_empty())
	for n in seen:
		assert_eq(C.SPECIES[C.species_index(n)]["layer"], "shrub")


func test_hero_trees_only_on_flat_forest() -> void:
	assert_true(C.hero_allowed(C.Ground.FOREST, 60.0, 5.0))
	assert_false(C.hero_allowed(C.Ground.OPEN, 60.0, 5.0))
	assert_false(C.hero_allowed(C.Ground.FOREST, 60.0, 25.0))
