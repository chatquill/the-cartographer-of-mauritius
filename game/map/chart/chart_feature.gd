class_name ChartFeature
extends RefCounted
## One named place on the chart (a peak or a landmark from data/*.json).

var id: StringName
## "peak", or the landmark kind from data/landmarks.json (waterfall, islet, bay ...).
var kind: StringName
## Modern / English name from the data file.
var name: String
## Dutch name of the time, only when the data file gives one (with its source).
var dutch_name := ""
var world: Vector2
var height_m := 0.0
## Higher wins label space.
var priority := 0
