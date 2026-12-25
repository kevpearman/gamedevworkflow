class_name SliceInput
extends RefCounted

## Input actions for the top-down slice. Registered in code so the slice and
## its tests share one definition and project.godot stays readable.
## Keyboard + mouse and gamepad are both covered.

const STICK_DEADZONE := 0.25

static func ensure() -> void:
	_action(&"move_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_action(&"move_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_action(&"move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_action(&"move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_action(&"use", [_key(KEY_E), _joy(JOY_BUTTON_X)])
	_action(&"fire", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_action(&"dash", [_key(KEY_SPACE), _key(KEY_SHIFT), _mouse(MOUSE_BUTTON_RIGHT), _joy(JOY_BUTTON_A)])
	_action(&"strike", [_key(KEY_F), _joy(JOY_BUTTON_RIGHT_SHOULDER)])
	_action(&"feel", [_key(KEY_TAB), _joy(JOY_BUTTON_BACK)])
	_action(&"body", [_key(KEY_Q), _joy(JOY_BUTTON_Y)])
	_action(&"live", [_key(KEY_V), _joy(JOY_BUTTON_DPAD_DOWN)])

static func _action(name: StringName, events: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name, STICK_DEADZONE)
	for ev in events:
		if not InputMap.action_has_event(name, ev):
			InputMap.action_add_event(name, ev)

static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e

static func _joy(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e

static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e
