extends InteractionZone
## A survey point on a peak. Build a cairn (R / Y): the cells below turn to ink and the
## cairn becomes a wake-up point. (The spyglass step from the GDD comes with that tool.)

@export var id: StringName = &"survey_point"
@export var name_key := ""
@export var cell_ids: Array[StringName] = []

const WAKE_OFFSET := Vector3(2.0, 0.3, 0.0)

var _flag: Node3D
var _cairn: Node3D


func _ready() -> void:
	super()
	_build_model()
	# Deferred so the level has snapped us onto the ground first.
	_register.call_deferred()
	Game.map_changed.connect(_refresh)
	_refresh()


func is_built() -> bool:
	return Game.journal.travel_points.has(id)


func prompt_text() -> String:
	return "" if is_built() else tr("PROMPT_BUILD_CAIRN")


func interact() -> void:
	if is_built():
		return
	Game.journal.unlock_travel_point(id)
	_refresh()
	for cell_id in cell_ids:
		Game.reveal.survey_cell(cell_id)
	Game.toast(tr("CAIRN_BUILT"))
	Game.save_game()


func _refresh() -> void:
	_flag.visible = not is_built()
	_cairn.visible = is_built()


func _build_model() -> void:
	var M := PlaceholderMeshes
	_flag = Node3D.new()
	add_child(_flag)
	M.add(_flag, M.cylinder(0.04, 0.04, 2.4, 6), Color(0.35, 0.25, 0.15), Vector3(0, 1.2, 0))
	M.add(_flag, M.box(Vector3(0.7, 0.45, 0.03)), Color(0.75, 0.2, 0.12), Vector3(0.37, 2.1, 0))
	_cairn = Node3D.new()
	add_child(_cairn)
	var stone := Color(0.55, 0.53, 0.5)
	M.add(_cairn, M.sphere(0.5), stone, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1.2, 0.6, 1.1))
	M.add(_cairn, M.sphere(0.38), stone.darkened(0.1), Vector3(0.05, 0.75, 0), Vector3.ZERO, Vector3(1.1, 0.65, 1))
	M.add(_cairn, M.sphere(0.26), stone, Vector3(-0.03, 1.1, 0.02), Vector3.ZERO, Vector3(1, 0.7, 1))
	M.add(_cairn, M.sphere(0.15), stone.lightened(0.1), Vector3(0, 1.35, 0))


func _register() -> void:
	Game.register_travel_point(id, global_position + WAKE_OFFSET, false)
	_refresh()
