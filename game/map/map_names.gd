class_name MapNames
extends RefCounted
## Which name a place shows on the chart: the modern one by default, or the Dutch
## name of the time when the setting is on AND the data file gives one.
## (No Dutch names are invented: without a `dutch_name` in data/, the modern name stays.)

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "map"
const KEY := "dutch_names"

var use_dutch := false


func display_name(feature: ChartFeature) -> String:
	if use_dutch and feature.dutch_name != "":
		return feature.dutch_name
	return feature.name


func load_setting(path := SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		use_dutch = bool(cfg.get_value(SECTION, KEY, false))


func save_setting(path := SETTINGS_PATH) -> Error:
	var cfg := ConfigFile.new()
	cfg.load(path)  # keep other sections; a missing file is fine
	cfg.set_value(SECTION, KEY, use_dutch)
	return cfg.save(path)
