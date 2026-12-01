class_name Journal
extends RefCounted
## What the player has found and carries: sketched entries, tools, unlocked travel points.

signal entry_added(id: StringName, kind: Kind)
signal travel_point_unlocked(id: StringName)

enum Kind { LANDMARK, CREATURE, PLANT }

const STARTING_TOOLS: Array[StringName] = [&"journal", &"compass"]

var entries := {}  # id -> Kind
var tools: Array[StringName] = []
var travel_points: Array[StringName] = []


func _init() -> void:
	_reset()


func _reset() -> void:
	entries = {}
	tools = STARTING_TOOLS.duplicate()
	travel_points = []


## Returns true if this was a new entry.
func add_entry(id: StringName, kind: Kind) -> bool:
	if entries.has(id):
		return false
	entries[id] = kind
	entry_added.emit(id, kind)
	return true


func has_entry(id: StringName) -> bool:
	return entries.has(id)


func count(kind: Kind) -> int:
	var n := 0
	for k in entries.values():
		if k == kind:
			n += 1
	return n


func add_tool(tool_id: StringName) -> void:
	if not tools.has(tool_id):
		tools.append(tool_id)


func has_tool(tool_id: StringName) -> bool:
	return tools.has(tool_id)


func unlock_travel_point(id: StringName) -> void:
	if travel_points.has(id):
		return
	travel_points.append(id)
	travel_point_unlocked.emit(id)


func to_dict() -> Dictionary:
	var e := {}
	for id in entries:
		e[String(id)] = int(entries[id])
	return {
		"entries": e,
		"tools": tools.map(func(t): return String(t)),
		"travel_points": travel_points.map(func(t): return String(t)),
	}


func from_dict(data: Dictionary) -> void:
	_reset()
	var e = data.get("entries", {})
	if e is Dictionary:
		for id in e:
			var kind := int(e[id]) if (e[id] is int or e[id] is float) else -1
			if kind >= 0 and kind < Kind.size():
				entries[StringName(str(id))] = kind as Kind
	for t in _array(data.get("tools", [])):
		add_tool(StringName(str(t)))
	for p in _array(data.get("travel_points", [])):
		if not travel_points.has(StringName(str(p))):
			travel_points.append(StringName(str(p)))


static func _array(value) -> Array:
	return value if value is Array else []
