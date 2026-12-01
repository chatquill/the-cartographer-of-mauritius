## Writes the input map from the GDD controls table into project.godot.
## Run once: godot --headless --path game -s res://tools/setup_input_map.gd
extends SceneTree

const DEADZONE := 0.2

func _init() -> void:
	var actions := {
		"move_forward": [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_back": [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)],
		"move_left": [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)],
		"look_left": [_axis(JOY_AXIS_RIGHT_X, -1.0)],
		"look_right": [_axis(JOY_AXIS_RIGHT_X, 1.0)],
		"look_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0)],
		"look_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0)],
		"sprint": [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK)],
		"walk": [_key(KEY_CTRL)],
		"jump": [_key(KEY_SPACE), _button(JOY_BUTTON_A)],
		"use_tool": [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		"tool_wheel": [_key(KEY_Q), _button(JOY_BUTTON_LEFT_SHOULDER)],
		"map": [_key(KEY_M), _key(KEY_TAB), _button(JOY_BUTTON_BACK)],
		"sketch": [_key(KEY_E), _button(JOY_BUTTON_X)],
		"interact": [_key(KEY_R), _button(JOY_BUTTON_Y)],
		"toggle_camera": [_key(KEY_V), _button(JOY_BUTTON_RIGHT_STICK)],
		"pause": [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)],
	}
	for action_name in actions:
		ProjectSettings.set_setting("input/" + action_name, {
			"deadzone": DEADZONE,
			"events": actions[action_name],
		})
	var err := ProjectSettings.save()
	print("input map saved: ", error_string(err))
	quit(0 if err == OK else 1)

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.device = -1
	e.physical_keycode = code
	return e

func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.device = -1
	e.button_index = button
	return e

func _button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = -1
	e.button_index = button
	return e

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = -1
	e.axis = axis
	e.axis_value = value
	return e
