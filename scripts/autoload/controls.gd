extends Node
## The only place gameplay input is read. Tracks which device was used last so
## aiming and on-screen prompts always match what the player is holding.

signal device_changed
signal joypad_lost

const STICK_NOISE := 0.3

var using_joypad := false
var joypad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		using_joypad = true
		joypad = pads[0]
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_use_device(true, event.device)
	elif event is InputEventJoypadMotion:
		# Resting sticks drift; don't let that steal focus from the mouse.
		if absf(event.axis_value) > STICK_NOISE:
			_use_device(true, event.device)
	elif event is InputEventKey or event is InputEventMouse:
		_use_device(false, joypad)


func get_move() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## Returns the aim direction, or zero while the right stick is centered.
func get_aim(to_mouse: Vector2) -> Vector2:
	var raw := to_mouse
	if using_joypad:
		raw = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	return raw.normalized()


func dart_pressed() -> bool:
	return Input.is_action_just_pressed("dart")


## Whether the player is actively aiming, not just holding an old direction.
func is_aiming() -> bool:
	if using_joypad:
		return not get_aim(Vector2.ZERO).is_zero_approx()
	return Input.get_last_mouse_velocity().length() > 20.0


func skip_held() -> bool:
	return Input.is_action_pressed("skip")


func move_prompt() -> String:
	return "Left stick" if using_joypad else "WASD"


func aim_prompt() -> String:
	return "Right stick" if using_joypad else "Mouse"


func dart_prompt() -> String:
	if not using_joypad:
		return "Click"
	return "R2" if _is_playstation() else "RT"


func skip_prompt() -> String:
	if not using_joypad:
		return "Space"
	return "Circle" if _is_playstation() else "B"


func _is_playstation() -> bool:
	var pad_name := Input.get_joy_name(joypad).to_lower()
	for hint: String in ["ps4", "ps5", "dualsense", "dualshock", "playstation"]:
		if hint in pad_name:
			return true
	return false


func _use_device(is_joypad: bool, device: int) -> void:
	if using_joypad == is_joypad and joypad == device:
		return
	using_joypad = is_joypad
	joypad = device
	device_changed.emit()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if not connected and using_joypad and device == joypad:
		joypad_lost.emit()
