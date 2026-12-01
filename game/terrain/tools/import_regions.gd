extends SceneTree
## Headless importer: reads region tiles written by tools/terrain/run.py and saves a
## Terrain3D data directory.
##
## godot --headless --path game --script res://terrain/tools/import_regions.gd -- \
##     <manifest.json> <res://output/dir or absolute dir> [--heights-only]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- <manifest.json> <output dir> [--heights-only]")
		quit(1)
		return
	var err := await _run(args[0], args[1], args.has("--heights-only"))
	quit(err)


func _run(manifest_path: String, out_dir: String, heights_only: bool) -> int:
	manifest_path = manifest_path.replace("\\", "/")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not parsed is Dictionary:
		push_error("cannot read manifest %s (%s)" % [manifest_path, error_string(FileAccess.get_open_error())])
		return 1
	var manifest: Dictionary = parsed
	var size: int = manifest.region_size
	var tile_dir := manifest_path.get_base_dir()

	var terrain := Terrain3D.new()
	root.add_child(terrain)
	await process_frame
	# Must be set once the node is in the tree, or Terrain3D resets it to 256.
	terrain.change_region_size(size)
	terrain.vertex_spacing = manifest.vertex_spacing
	if terrain.get_region_size() != size:
		push_error("region size is %d, wanted %d" % [terrain.get_region_size(), size])
		return 1

	var t0 := Time.get_ticks_msec()
	for reg: Dictionary in manifest.regions:
		var images: Array[Image] = [null, null, null]
		images[Terrain3DRegion.TYPE_HEIGHT] = _load_raw(tile_dir.path_join(reg.name + ".f32"), size)
		if manifest.has_control and not heights_only:
			images[Terrain3DRegion.TYPE_CONTROL] = _load_raw(tile_dir.path_join(reg.name + ".u32"), size)
		if manifest.get("has_color", false) and not heights_only:
			images[Terrain3DRegion.TYPE_COLOR] = _load_rgba(tile_dir.path_join(reg.name + ".c32"), size)
		if images[Terrain3DRegion.TYPE_HEIGHT] == null:
			return 1
		var pos := Vector3(reg.world_x, 0.0, reg.world_z)
		terrain.data.import_images(images, pos, 0.0, 1.0)
	print("imported %d regions in %d ms" % [manifest.regions.size(), Time.get_ticks_msec() - t0])

	var abs_dir := ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	for f in DirAccess.get_files_at(abs_dir):
		if f.begins_with("terrain3d") and f.ends_with(".res"):
			DirAccess.remove_absolute(abs_dir.path_join(f))
	terrain.data.save_directory(out_dir)
	print("saved %d regions to %s" % [terrain.data.get_region_count(), out_dir])
	return 0


## Colour map tiles: RGBA8 (R in the low byte), written by tools/terrain/control.py colour().
func _load_rgba(path: String, size: int) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() != size * size * 4:
		push_error("bad colour tile %s (%d bytes)" % [path, bytes.size()])
		return null
	return Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, bytes)


## Raw little-endian 32-bit tiles. Control tiles are uint32 bit fields stored in an RF image,
## which is how Terrain3D keeps them (see doc controlmap_format.md).
func _load_raw(path: String, size: int) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() != size * size * 4:
		push_error("bad tile %s (%d bytes)" % [path, bytes.size()])
		return null
	return Image.create_from_data(size, size, false, Image.FORMAT_RF, bytes)
