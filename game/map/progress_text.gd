class_name ProgressText
extends RefCounted
## Builds the progress line on the map screen, e.g. "Map 64% — 3 regions left".
## Wording lives in i18n/strings.csv.


static func format(percent: int, regions_left: int) -> String:
	var key := "MAP_PROGRESS_MANY"
	if regions_left == 0:
		key = "MAP_PROGRESS_DONE"
	elif regions_left == 1:
		key = "MAP_PROGRESS_ONE"
	var template := String(TranslationServer.translate(key))
	return template.format({"percent": percent, "regions": regions_left})
