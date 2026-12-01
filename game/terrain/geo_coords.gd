class_name GeoCoords
extends RefCounted
## Converts real-world latitude/longitude (WGS84) to game world positions and back.
##
## World frame (same as tools/terrain/config.py):
##   - Projection UTM zone 40 south (EPSG:32740), 1 unit = 1 metre.
##   - World (0, 0, 0) = UTM E 557000, N 7761000 (about 20.2478 S, 57.5458 E), at sea level.
##   - +X is east, -Z is north, +Y is height above sea level.
##
## Usage: var pos := GeoCoords.latlon_to_world(-20.38, 57.72)   # lat, lon in degrees
## Then snap to the ground with the terrain scene's get_height(pos.x, pos.z).

const ORIGIN_E := 557000.0
const ORIGIN_N := 7761000.0

# UTM zone 40 south on the WGS84 ellipsoid.
const _A := 6378137.0
const _F := 1.0 / 298.257223563
const _K0 := 0.9996
const _FALSE_E := 500000.0
const _FALSE_N := 10000000.0
const _LON0_DEG := 57.0


static func latlon_to_world(lat_deg: float, lon_deg: float, height: float = 0.0) -> Vector3:
	var utm := latlon_to_utm(lat_deg, lon_deg)
	return Vector3(utm[0] - ORIGIN_E, height, ORIGIN_N - utm[1])


## Returns [latitude, longitude] in degrees (64-bit). Ignores pos.y.
static func world_to_latlon(pos: Vector3) -> PackedFloat64Array:
	return utm_to_latlon(pos.x + ORIGIN_E, ORIGIN_N - pos.z)


## Returns [easting, northing] in metres, Krueger series (sub-millimetre near Mauritius).
## 64-bit array because Vector2 is 32-bit and would round northings to 0.5 m.
static func latlon_to_utm(lat_deg: float, lon_deg: float) -> PackedFloat64Array:
	var n := _F / (2.0 - _F)
	var big_a := _A / (1.0 + n) * (1.0 + n * n / 4.0 + pow(n, 4) / 64.0)
	var alpha := [
		n / 2.0 - 2.0 * n * n / 3.0 + 5.0 * pow(n, 3) / 16.0,
		13.0 * n * n / 48.0 - 3.0 * pow(n, 3) / 5.0,
		61.0 * pow(n, 3) / 240.0,
	]
	var phi := deg_to_rad(lat_deg)
	var dlon := deg_to_rad(lon_deg - _LON0_DEG)
	var c := 2.0 * sqrt(n) / (1.0 + n)
	var t := sinh(_atanh(sin(phi)) - c * _atanh(c * sin(phi)))
	var xi := atan2(t, cos(dlon))
	var eta := _atanh(sin(dlon) / sqrt(1.0 + t * t))
	var e := eta
	var nn := xi
	for j in range(1, 4):
		e += alpha[j - 1] * cos(2.0 * j * xi) * sinh(2.0 * j * eta)
		nn += alpha[j - 1] * sin(2.0 * j * xi) * cosh(2.0 * j * eta)
	return PackedFloat64Array([_FALSE_E + _K0 * big_a * e, _FALSE_N + _K0 * big_a * nn])


## Returns [latitude, longitude] in degrees (64-bit).
static func utm_to_latlon(easting: float, northing: float) -> PackedFloat64Array:
	var n := _F / (2.0 - _F)
	var big_a := _A / (1.0 + n) * (1.0 + n * n / 4.0 + pow(n, 4) / 64.0)
	var beta := [
		n / 2.0 - 2.0 * n * n / 3.0 + 37.0 * pow(n, 3) / 96.0,
		n * n / 48.0 + pow(n, 3) / 15.0,
		17.0 * pow(n, 3) / 480.0,
	]
	var delta := [
		2.0 * n - 2.0 * n * n / 3.0 - 2.0 * pow(n, 3),
		7.0 * n * n / 3.0 - 8.0 * pow(n, 3) / 5.0,
		56.0 * pow(n, 3) / 15.0,
	]
	var xi := (northing - _FALSE_N) / (_K0 * big_a)
	var eta := (easting - _FALSE_E) / (_K0 * big_a)
	var xi_p := xi
	var eta_p := eta
	for j in range(1, 4):
		xi_p -= beta[j - 1] * sin(2.0 * j * xi) * cosh(2.0 * j * eta)
		eta_p -= beta[j - 1] * cos(2.0 * j * xi) * sinh(2.0 * j * eta)
	var chi := asin(sin(xi_p) / cosh(eta_p))
	var phi := chi
	for j in range(1, 4):
		phi += delta[j - 1] * sin(2.0 * j * chi)
	var lon := deg_to_rad(_LON0_DEG) + atan(sinh(eta_p) / cos(xi_p))
	return PackedFloat64Array([rad_to_deg(phi), rad_to_deg(lon)])


static func _atanh(x: float) -> float:
	return 0.5 * log((1.0 + x) / (1.0 - x))
