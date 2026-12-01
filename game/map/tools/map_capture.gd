extends Node
## Developer tool: screenshots of the parchment map in three states.
##   godot --path game res://map/tools/map_capture.tscn -- --fresh --out=<folder>
## Writes parchment-map-1-blank.png, -2-partly-explored.png, -3-fully-revealed.png
## and prints how long opening the map took (CAPTURE lines).

const LEVEL := "res://levels/grand_port.tscn"
const TIMEOUT := 120.0

var _out := "user://"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.get_slice("=", 1)
	var level: Node = load(LEVEL).instantiate()
	add_child(level)
	_run.call_deferred(level)


func _run(level: Node) -> void:
	var map: Node = level.get_node("MapScreen")
	var t := 0.0
	while not map.is_chart_ready() and t < TIMEOUT:
		await get_tree().process_frame
		t += get_process_delta_time()
	print("CAPTURE chart ready after %.1f s" % t)
	await _shot(map, "parchment-map-1-blank.png")

	# Partly explored: walk from the camp south along the bay toward Mare aux Songes
	# (pencil), survey the Lion Mountain cell (ink) and sketch Lion Mountain.
	var camp: Vector3 = Game.travel_positions.values()[0]
	var songes := GeoCoords.latlon_to_world(-20.447, 57.696)
	var pos := Vector2(camp.x, camp.z)
	var goal := Vector2(songes.x, songes.z)
	for leg in [Vector2(camp.x - 6000.0, camp.z + 1500.0), Vector2(camp.x - 5000.0, goal.y), goal]:
		for k in 90:
			Game.reveal.update_player_position(pos)
			pos = _land_step(level, pos, leg, 90.0)
	for cell in Game.reveal.cells():
		if String(cell.id).contains("lion"):
			Game.reveal.survey_cell(cell.id)
	Game.record_sketch(&"lion_mountain")
	print("CAPTURE pencilled or inked pixels: %d of %d" % [Game.reveal.mask.count_at_least(RevealMask.PENCIL), Game.reveal.mask.pixel_count()])
	await _shot(map, "parchment-map-2-partly-explored.png")

	# Fully revealed: every cell surveyed and every pixel inked.
	for cell in Game.reveal.cells():
		Game.reveal.survey_cell(cell.id)
	var mask := Game.reveal.mask
	for i in mask.pixel_count():
		mask.set_state(i, RevealMask.INK)
	for id in Game.entries:
		Game.record_sketch(id)
	await _shot(map, "parchment-map-3-fully-revealed.png")
	get_tree().quit()


## One step toward the goal, turning as little as needed to stay on land.
func _land_step(level: Node, from: Vector2, goal: Vector2, step: float) -> Vector2:
	var dir := (goal - from).normalized()
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var p := from + dir.rotated(turn) * step
		if level.ground_height(p.x, p.y) > 1.0:
			return p
	return from + dir * step


func _shot(map: Node, file: String) -> void:
	var t0 := Time.get_ticks_usec()
	map.open()
	print("CAPTURE map open took %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for i in 6:
		await get_tree().process_frame
	var labels: ChartLabels = map._labels
	labels.invalidate()
	t0 = Time.get_ticks_usec()
	labels._ensure_placement()
	print("CAPTURE label placement took %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await RenderingServer.frame_post_draw
	var path := _out.path_join(file)
	get_viewport().get_texture().get_image().save_png(path)
	print("CAPTURE saved %s" % path)
	map.close()
	await get_tree().process_frame
