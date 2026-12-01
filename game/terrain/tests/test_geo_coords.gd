extends GutTest
## Reference values from pyproj 3.8 (EPSG:4326 -> EPSG:32740).

const TOL_M := 0.01
const TOL_DEG := 2e-7


func test_origin_maps_to_world_zero() -> void:
	var p := GeoCoords.latlon_to_world(-20.247825351093816, 57.545758729501735)
	assert_almost_eq(p.x, 0.0, TOL_M)
	assert_almost_eq(p.z, 0.0, TOL_M)


func test_grand_port_utm_matches_pyproj() -> void:
	var utm := GeoCoords.latlon_to_utm(-20.38, 57.72)
	assert_almost_eq(utm[0], 575134.8903290598, TOL_M)
	assert_almost_eq(utm[1], 7746302.576657712, TOL_M)


func test_world_axes_east_is_plus_x_north_is_minus_z() -> void:
	var p := GeoCoords.latlon_to_world(-20.38, 57.72, 12.5)
	assert_almost_eq(p.x, 18134.890329059795, TOL_M)
	assert_almost_eq(p.z, 14697.42334228754, TOL_M)
	assert_eq(p.y, 12.5)


func test_far_points_match_pyproj() -> void:
	var round_island := GeoCoords.latlon_to_world(-19.85, 57.785)
	assert_almost_eq(round_island.x, 25194.597441489925, TOL_M)
	assert_almost_eq(round_island.z, -43926.35034173913, TOL_M)
	var west := GeoCoords.latlon_to_world(-20.30, 57.30)
	assert_almost_eq(west.x, -25678.20214241196, TOL_M)
	assert_almost_eq(west.z, 5708.322351444513, TOL_M)


func test_round_trip_world_to_latlon() -> void:
	var ll := GeoCoords.world_to_latlon(Vector3(18134.890329059795, 0, 14697.42334228754))
	assert_almost_eq(ll[0], -20.38, TOL_DEG)
	assert_almost_eq(ll[1], 57.72, TOL_DEG)


func test_round_trip_many_points() -> void:
	for lat in [-19.8, -20.1, -20.35, -20.55]:
		for lon in [57.25, 57.5, 57.82]:
			var ll := GeoCoords.world_to_latlon(GeoCoords.latlon_to_world(lat, lon))
			assert_almost_eq(ll[0], lat, TOL_DEG)
			assert_almost_eq(ll[1], lon, TOL_DEG)
