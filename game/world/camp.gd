extends InteractionZone
## A camp: tent, fire, barrels. Rest here (R / Y) to heal fully and save.
## Unlocks as a wake-up point the first time the player reaches it.

@export var id: StringName = &"camp"
@export var name_key := "CAMP_NAME"
@export var unlocked_at_start := false

const WAKE_OFFSET := Vector3(3.0, 0.3, 2.0)


func _ready() -> void:
	super()
	_build_model()
	# Deferred so the level has snapped us onto the ground first.
	_register.call_deferred()


func _on_player_arrived() -> void:
	if not Game.journal.travel_points.has(id):
		Game.journal.unlock_travel_point(id)
		Game.toast(tr("CAMP_FOUND").format({"name": tr(name_key)}))


func prompt_text() -> String:
	return tr("PROMPT_REST")


func interact() -> void:
	Game.player.health.restore_full()
	var saved := Game.save_game()
	Game.toast(tr("RESTED_SAVED" if saved else "RESTED_NOT_SAVED"))


func _build_model() -> void:
	var M := PlaceholderMeshes
	var canvas := Color(0.86, 0.82, 0.7)
	M.add(self, M.prism(Vector3(2.6, 1.8, 3.2)), canvas, Vector3(-3, 0.9, -1), Vector3(0, 20, 0))
	M.add(self, M.cylinder(0.6, 0.7, 0.15, 10), Color(0.35, 0.33, 0.3), Vector3(0, 0.07, 0))
	for i in 3:
		M.add(self, M.cylinder(0.05, 0.05, 0.9, 6), Color(0.3, 0.2, 0.12), Vector3(0, 0.25, 0), Vector3(80, i * 60.0, 0))
	var flame := M.add(self, M.cylinder(0.0, 0.25, 0.5, 8), Color(1.0, 0.55, 0.15), Vector3(0, 0.4, 0))
	var mat := flame.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 3.0
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 2.0
	light.omni_range = 9.0
	light.position = Vector3(0, 1.0, 0)
	add_child(light)
	for p in [Vector3(2.2, 0.45, -1.5), Vector3(2.9, 0.45, -0.9)]:
		M.add(self, M.cylinder(0.32, 0.32, 0.9, 12), Color(0.45, 0.3, 0.17), p)


func _register() -> void:
	Game.register_travel_point(id, global_position + WAKE_OFFSET, unlocked_at_start)
