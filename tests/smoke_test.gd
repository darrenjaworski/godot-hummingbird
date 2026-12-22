extends Node
## Headless smoke test: godot --headless --path . res://tests/smoke_test.tscn
## Drives the real main scene with synthetic gamepad events.

var _failures := 0
var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	_main.get_node("World/SpawnTimer").autostart = false
	add_child(_main)
	var player: Player = _main.player

	_axis(JOY_AXIS_LEFT_X, 1.0)
	await _frames(10)
	_check(player.position.x > 325.0, "left stick moves the player")
	_check(Controls.using_joypad, "stick input selects the gamepad")
	_axis(JOY_AXIS_LEFT_X, 0.0)

	_axis(JOY_AXIS_RIGHT_Y, -1.0)
	await _frames(3)
	_check(player.aim.is_equal_approx(Vector2.UP), "right stick aims")
	_axis(JOY_AXIS_RIGHT_Y, 0.0)
	await _frames(3)
	_check(player.aim.is_equal_approx(Vector2.UP), "aim holds when the stick is centered")

	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(2)
	_check(player.charges == 1, "trigger spends one dart")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await get_tree().create_timer(1.1).timeout
	_check(player.charges == 2, "darts recharge over time")

	player.position = Vector2(320, 180)
	_main.spawn_enemy()
	var enemy: Enemy = _main.enemies.get_child(0)
	enemy.position = player.position + Vector2(5, -60)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await get_tree().create_timer(0.5).timeout
	_check(_main.score == 1, "dart kills an enemy in its path")
	_check(player.charges == 2, "a kill refunds the dart")
	_check(not player.is_darting(), "holding the trigger does not repeat")
	_check(is_equal_approx(Engine.time_scale, 1.0), "hit-stop ends")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)

	await get_tree().create_timer(1.1).timeout
	player.position = Vector2(600, 180)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await get_tree().create_timer(0.1).timeout
	_check(player.aim.is_equal_approx(Vector2.RIGHT), "aim follows movement without the right stick")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await get_tree().create_timer(0.3).timeout
	_check(player.position.x < 580.0, "dart bounces off a wall")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)

	player.aim_follows_move = false
	_axis(JOY_AXIS_LEFT_X, -1.0)
	await get_tree().create_timer(0.1).timeout
	_check(player.aim.is_equal_approx(Vector2.RIGHT), "aim holds when following is off")
	_axis(JOY_AXIS_LEFT_X, 0.0)

	var up := Vector2.UP
	_check(Player.assisted_aim(Vector2.ZERO, up, [Vector2(50, 0)], 160.0, 0.25) == up,
			"aim assist ignores targets outside the cone")

	await _button(JOY_BUTTON_START)
	_check(get_tree().paused and _main.resume_button.has_focus(), "Start pauses with focus set")
	await _button(JOY_BUTTON_A)
	_check(not get_tree().paused, "A resumes")

	Controls.joypad_lost.emit()
	_check(get_tree().paused, "losing the controller pauses")
	_main._close_menu()

	player.health = 1
	player.take_hit()
	_check(_main.game_over and _main.restart_button.has_focus(), "death offers restart")

	print("ALL TESTS PASSED" if _failures == 0 else "%d FAILED" % _failures)
	get_tree().quit(mini(_failures, 1))


func _check(ok: bool, what: String) -> void:
	print("ok: " if ok else "FAIL: ", what)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _button(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(1)
