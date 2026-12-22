extends Node
## Game feel: rumble, screen shake and hit-stop. Rumble and shake can be turned off.

const SHAKE_DECAY := 30.0
const HIT_STOP_SCALE := 0.05

var rumble_enabled := true
var shake_enabled := true

var _shake := 0.0
var _stop_id := 0


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, SHAKE_DECAY * delta)


func rumble(weak: float, strong: float, seconds: float) -> void:
	if rumble_enabled and Controls.using_joypad:
		Input.start_joy_vibration(Controls.joypad, weak, strong, seconds)


func shake(pixels: float) -> void:
	if shake_enabled:
		_shake = maxf(_shake, pixels)


func shake_offset() -> Vector2:
	return Vector2.from_angle(randf() * TAU) * _shake


## Briefly slows the whole game. A newer hit-stop replaces an older one.
func hit_stop(seconds: float) -> void:
	_stop_id += 1
	var id := _stop_id
	Engine.time_scale = HIT_STOP_SCALE
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _stop_id:
		Engine.time_scale = 1.0
