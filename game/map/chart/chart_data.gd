class_name ChartData
extends RefCounted
## Reads peaks and landmarks (bundled copies of data/*.json in res://map/data/)
## and turns them into chart features in world coordinates.
## Names come only from the data files; nothing is invented here.

const PEAKS_PATH := "res://map/data/peaks.json"
const LANDMARKS_PATH := "res://map/data/landmarks.json"

## Label priority by kind (peaks add their height on top).
const KIND_PRIORITY := {
	&"peak": 300, &"crater_lake": 260, &"waterfall": 250, &"crater": 240, &"bay": 230,
	&"lagoon_bay": 225, &"islet": 220, &"headland": 210, &"marsh": 200, &"cave": 190,
	&"sea_cliff": 180, &"plateau": 170,
}
const DEFAULT_PRIORITY := 150


static func load_features(bounds: Rect2) -> Array[ChartFeature]:
	return features_from(_read(PEAKS_PATH, "peaks"), _read(LANDMARKS_PATH, "landmarks"), bounds)


static func load_modern_water_points(bounds: Rect2) -> PackedVector2Array:
	return modern_water_points(_read(LANDMARKS_PATH, "landmarks"), bounds)


static func features_from(peaks: Array, landmarks: Array, bounds: Rect2) -> Array[ChartFeature]:
	var out: Array[ChartFeature] = []
	for rec: Dictionary in peaks:
		var f := _feature(rec, &"peak", bounds)
		if f:
			f.height_m = float(rec.get("height_m", 0.0) if rec.get("height_m") != null else 0.0)
			f.priority = KIND_PRIORITY[&"peak"] + int(f.height_m / 10.0)
			out.append(f)
	for rec: Dictionary in landmarks:
		if rec.get("natural_in_1598") == false:
			continue
		var f := _feature(rec, StringName(str(rec.get("kind", ""))), bounds)
		if f:
			f.priority = KIND_PRIORITY.get(f.kind, DEFAULT_PRIORITY)
			out.append(f)
	return out


## Modern lakes (reservoirs) that the 1598 chart must leave out.
static func modern_water_points(landmarks: Array, bounds: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for rec: Dictionary in landmarks:
		if rec.get("natural_in_1598") != false or rec.get("lat") == null or rec.get("lon") == null:
			continue
		var w := GeoCoords.latlon_to_world(float(rec.lat), float(rec.lon))
		if bounds.has_point(Vector2(w.x, w.z)):
			out.append(Vector2(w.x, w.z))
	return out


static func _feature(rec: Dictionary, kind: StringName, bounds: Rect2) -> ChartFeature:
	if rec.get("lat") == null or rec.get("lon") == null or str(rec.get("name", "")) == "":
		return null
	var w := GeoCoords.latlon_to_world(float(rec.lat), float(rec.lon))
	var world := Vector2(w.x, w.z)
	if not bounds.has_point(world):
		return null
	var f := ChartFeature.new()
	f.id = StringName(str(rec.get("id", rec.name)))
	f.kind = kind
	f.name = str(rec.name)
	var dutch = rec.get("dutch_name")
	f.dutch_name = str(dutch) if dutch != null else ""
	f.world = world
	return f


static func _read(path: String, key: String) -> Array:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_warning("Chart data missing: %s" % path)
		return []
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary or not parsed.get(key) is Array:
		push_warning("Chart data unreadable: %s" % path)
		return []
	return parsed[key]
