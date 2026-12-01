extends GutTest

func test_plural_regions() -> void:
	assert_eq(ProgressText.format(64, 3), "Map 64% — 3 regions left")

func test_single_region() -> void:
	assert_eq(ProgressText.format(90, 1), "Map 90% — 1 region left")

func test_complete() -> void:
	assert_eq(ProgressText.format(100, 0), "Map 100% — all regions surveyed")
