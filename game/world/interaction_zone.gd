class_name InteractionZone
extends Node3D
## Base for things the player can use with R / Y while standing near them (camps, cairns).

@export var radius := 5.0

var _area: Area3D


func _ready() -> void:
	_area = Area3D.new()
	_area.name = "Zone"
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	_area.add_child(shape)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body == Game.player:
		_on_player_arrived()
		Game.set_interactable(self)


func _on_body_exited(body: Node3D) -> void:
	if body == Game.player:
		Game.clear_interactable(self)


func _on_player_arrived() -> void:
	pass


func prompt_text() -> String:
	return ""


func interact() -> void:
	pass
