class_name SaveGame
extends RefCounted
## The one save file: reveal mask, surveyed cells, journal (sketches, tools, travel points)
## and player position. JSON with the mask zstd-compressed and base64-encoded.

const VERSION := 1
const DEFAULT_PATH := "user://save.json"

var mask_bytes := PackedByteArray()
var surveyed_cells: Array[StringName] = []
var journal := {}
var player_position := Vector3.ZERO
var player_yaw := 0.0

static var _base64 := RegEx.create_from_string("^[A-Za-z0-9+/]*={0,2}$")


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"mask": Marshalls.raw_to_base64(mask_bytes.compress(FileAccess.COMPRESSION_ZSTD)),
		"mask_size": mask_bytes.size(),
		"surveyed_cells": surveyed_cells.map(func(c): return String(c)),
		"journal": journal,
		"player": {
			"x": player_position.x, "y": player_position.y, "z": player_position.z,
			"yaw": player_yaw,
		},
	}


## Writes to a temp file first, then swaps it in, so a crash never leaves half a save.
func write(path := DEFAULT_PATH) -> Error:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	return DirAccess.rename_absolute(tmp, path)


## Returns null if the file is missing, unreadable, or from another version.
static func read(path := DEFAULT_PATH) -> SaveGame:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return from_dict(json.data) if json.data is Dictionary else null


static func from_dict(d: Dictionary) -> SaveGame:
	if int(d.get("version", -1)) != VERSION:
		return null
	var encoded := str(d.get("mask", ""))
	var size := int(d.get("mask_size", 0))
	if size < 0 or _base64.search(encoded) == null:
		return null
	var s := SaveGame.new()
	if size > 0:
		var packed := Marshalls.base64_to_raw(encoded)
		if packed.is_empty():
			return null
		s.mask_bytes = packed.decompress(size, FileAccess.COMPRESSION_ZSTD)
		if s.mask_bytes.size() != size:
			return null
	for c in d.get("surveyed_cells", []):
		s.surveyed_cells.append(StringName(str(c)))
	var j = d.get("journal", {})
	s.journal = j if j is Dictionary else {}
	var p = d.get("player", {})
	if p is Dictionary:
		s.player_position = Vector3(float(p.get("x", 0)), float(p.get("y", 0)), float(p.get("z", 0)))
		s.player_yaw = float(p.get("yaw", 0))
	return s
