extends SceneTree
## Memory gate probe, driven by tools/terrain/memtest.py. Run with a window (real GPU).
## -- <data dir or "none"> <result.json>

const SETTLE_FRAMES := 300


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var data_dir: String = args[0]
	var out_path: String = args[1]

	var terrain := Terrain3D.new()
	root.add_child(terrain)
	await process_frame
	# region size comes from the data directory when it loads
	terrain.vertex_spacing = 4.0
	var mat := Terrain3DMaterial.new()
	mat.show_checkered = false
	mat.show_grey = true
	terrain.material = mat

	var cam := Camera3D.new()
	cam.far = 100000.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 9000, 30000), Vector3(0, 0, -4000))
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	root.add_child(sun)
	await process_frame

	var mem_before := OS.get_static_memory_usage()
	var t0 := Time.get_ticks_usec()
	if data_dir != "none":
		terrain.data_directory = data_dir
	var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var t1 := Time.get_ticks_usec()
	await process_frame
	await process_frame
	var first_frames_ms := (Time.get_ticks_usec() - t1) / 1000.0

	var fps_sum := 0.0
	for i in SETTLE_FRAMES:
		await process_frame
		if i >= SETTLE_FRAMES - 60:
			fps_sum += Performance.get_monitor(Performance.TIME_FPS)

	var result := {
		"data_dir": data_dir,
		"regions": terrain.data.get_region_count(),
		"load_ms": load_ms,
		"first_two_frames_ms": first_frames_ms,
		"static_mem_before_mb": mem_before / 1048576.0,
		"static_mem_after_mb": OS.get_static_memory_usage() / 1048576.0,
		"static_mem_peak_mb": OS.get_static_memory_peak_usage() / 1048576.0,
		"video_mem_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"texture_mem_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"buffer_mem_mb": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		"fps_avg_last_60": fps_sum / 60.0,
		"gpu": RenderingServer.get_video_adapter_name(),
		"height_range": [terrain.data.get_height_range().x, terrain.data.get_height_range().y],
	}
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, " "))
	f.close()
	print(JSON.stringify(result))
	quit(0)
