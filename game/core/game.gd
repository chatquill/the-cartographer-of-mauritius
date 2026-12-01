extends Node
## Autoload "Game": the running game's shared state (journal, map reveal, travel points)
## and the glue between level, player, HUD and save file.

signal toast_requested(text: String)
signal prompt_changed(text: String)
signal sketch_state_changed(entry: SketchEntry, progress: float, holding: bool)
signal map_changed

const REVEAL_INTERVAL := 0.2
const FRESH_SAVE_PATH := "user://fresh_run_save.json"
const WAKE_LIFT := 0.3

var journal := Journal.new()
var reveal: MapReveal
var level: Node3D
var player: CharacterBody3D
var hud: CanvasLayer
var water_level := 0.0
var save_path := SaveGame.DEFAULT_PATH
var entries := {}            # id -> SketchEntry
var travel_positions := {}   # id -> Vector3 (where the player wakes)

var _interactable: Node
var _control_locks := 0
var _ignore_save := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg == "--fresh":
			# Fresh runs (and captures) never touch the real save file.
			_ignore_save = true
			save_path = FRESH_SAVE_PATH
		elif arg.begins_with("--save-path="):
			save_path = arg.get_slice("=", 1)
		elif arg.begins_with("--capture="):
			var capture: Node = load("res://tools/capture.gd").new()
			capture.name = "Capture"
			add_child(capture)
	if _ignore_save and FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)


## Called by a level as it enters the tree, before its children register themselves.
func reset_for_level(new_level: Node3D) -> void:
	level = new_level
	reveal = null
	journal = Journal.new()
	entries = {}
	travel_positions = {}
	_interactable = null
	_control_locks = 0


## Called by a level once its terrain and survey cells are ready.
func begin_level(new_reveal: MapReveal) -> void:
	reveal = new_reveal
	reveal.cell_surveyed.connect(_on_cell_surveyed)


func register_entry(entry: SketchEntry) -> void:
	entries[entry.id] = entry


func register_travel_point(id: StringName, wake_position: Vector3, unlocked: bool) -> void:
	travel_positions[id] = wake_position
	if unlocked:
		journal.unlock_travel_point(id)


func record_sketch(id: StringName) -> void:
	var entry: SketchEntry = entries.get(id)
	if entry == null:
		return
	var is_new := journal.add_entry(id, entry.kind)
	var key := "SKETCHED" if is_new else "ALREADY_SKETCHED"
	toast(tr(key).format({"name": entry.display_name()}))
	if is_new:
		map_changed.emit()


func main_landmarks() -> Vector2i:
	var found := 0
	var total := 0
	for entry: SketchEntry in entries.values():
		if entry.is_main:
			total += 1
			if journal.has_entry(entry.id):
				found += 1
	return Vector2i(found, total)


func progress_text() -> String:
	if reveal == null:
		return ""
	var lm := main_landmarks()
	return ProgressText.format(reveal.progress_percent(lm.x, lm.y), reveal.regions_left())


func update_player_reveal(world_position: Vector3) -> void:
	if reveal:
		reveal.update_player_position(Vector2(world_position.x, world_position.z))


func respawn_position(from: Vector3, fallback: Vector3) -> Vector3:
	var id := TravelPoints.nearest(from, travel_positions, journal.travel_points)
	var pos: Vector3 = travel_positions[id] if id != &"" else fallback
	if level and level.has_method("ground_height"):
		var ground: float = level.ground_height(pos.x, pos.z)
		if not is_nan(ground):
			pos.y = ground + WAKE_LIFT
	return pos


func toast(text: String) -> void:
	toast_requested.emit(text)


# --- interaction (camps, cairns) ---

func set_interactable(node: Node) -> void:
	_interactable = node
	prompt_changed.emit(node.prompt_text() if node else "")


func clear_interactable(node: Node) -> void:
	if _interactable == node:
		set_interactable(null)


func interact() -> void:
	if _interactable and not is_control_locked():
		_interactable.interact()
		prompt_changed.emit(_interactable.prompt_text() if _interactable else "")


# --- control lock (map open, fading after a fall) ---

func lock_control() -> void:
	_control_locks += 1


func unlock_control() -> void:
	_control_locks = maxi(0, _control_locks - 1)


func is_control_locked() -> bool:
	return _control_locks > 0


# --- save / load ---

func save_game() -> bool:
	if reveal == null or player == null:
		return false
	var s := SaveGame.new()
	s.mask_bytes = reveal.mask.to_bytes()
	s.surveyed_cells = reveal.surveyed_ids()
	s.journal = journal.to_dict()
	s.player_position = player.get_safe_position()
	s.player_yaw = player.get_look_yaw()
	var err := s.write(save_path)
	if err != OK:
		push_warning("Could not save the game: %s" % error_string(err))
	return err == OK


## Applies the save file to the current level. Returns it (for the player position), or null.
func load_game() -> SaveGame:
	if _ignore_save or reveal == null:
		return null
	var s := SaveGame.read(save_path)
	if s == null:
		return null
	if not reveal.load_state(s.mask_bytes, s.surveyed_cells):
		push_warning("Save file is for a different map; starting fresh.")
		return null
	# Camps unlocked at start register after this (deferred), so they stay unlocked.
	journal.from_dict(s.journal)
	map_changed.emit()
	return s


func _on_cell_surveyed(cell_id: StringName) -> void:
	var name_key := ""
	for cell in reveal.cells():
		if cell.id == cell_id:
			name_key = cell.name_key
	toast(tr("CELL_SURVEYED").format({"name": tr(name_key) if name_key != "" else String(cell_id)}))
	map_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player and is_instance_valid(player):
		save_game()
