extends Node
## Headless smoke test: godot --headless --path . res://tests/smoke_test.tscn
## Drives the real main scene with synthetic gamepad events.

var _failures := 0
var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_main.spawn_timer.stop()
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
	_check(not _main.hint.visible, "the hint hides after the first dart")
	_check(player.recharge_progress() < 0.5, "a spent dart starts recharging from empty")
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

	await _test_shield(player)
	await _test_upgrades(player)
	await _test_wave_loop(player)
	await _test_sound(player)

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

	# Let the last sound finish; quitting mid-sound logs a leak warning.
	await get_tree().create_timer(0.6).timeout
	print("ALL TESTS PASSED" if _failures == 0 else "%d FAILED" % _failures)
	get_tree().quit(mini(_failures, 1))


func _test_shield(player: Player) -> void:
	var enemy: Enemy = load("res://scenes/shielded_enemy.tscn").instantiate()
	enemy.position = Vector2(320, 100)
	_main.enemies.add_child(enemy)
	enemy.facing = Vector2.DOWN
	player.position = Vector2(320, 160)
	player._dart_direction = Vector2.UP
	player._dart_left = 0.14
	player._dart_bounces = 0
	await get_tree().create_timer(0.3).timeout
	_check(is_instance_valid(enemy) and player.position.y > 130.0, "a shield deflects a frontal dart")
	enemy.facing = Vector2.DOWN
	_check(enemy.take_dart(enemy.position + Vector2.UP * 20.0) == Enemy.Hit.KILLED,
			"a shielded enemy dies from behind")


func _test_upgrades(player: Player) -> void:
	player.add_upgrade(Upgrades.BANK_SHOT)
	player.charges = 1
	player._dart_bounces = 0
	player._on_kill()
	_check(player.charges == 2, "a straight kill refunds one dart")
	player._dart_bounces = 1
	player._on_kill()
	_check(player.charges == 3, "Bank Shot goes past the dart limit")
	player._dart_bounces = 0
	player._on_kill()
	_check(player.charges == 3, "a straight kill keeps banked darts")

	player.add_upgrade(Upgrades.RICOCHET)
	player._dart_left = 0.1
	player._bounce(Vector2.UP)
	_check(player._dart_left > 0.1, "Ricochet extends the dart")
	player._dart_left = 0.0

	player.add_upgrade(Upgrades.SLIPSTREAM)
	player._on_kill()
	_check(player._move_speed() > player.speed, "Slipstream speeds the player up")
	await get_tree().create_timer(0.2).timeout


func _test_wave_loop(player: Player) -> void:
	_main._to_spawn = 1
	_main._alive = 0
	_main.spawn_enemy()
	var last: Enemy = _main.enemies.get_child(-1)
	last.take_dart(last.position)
	await get_tree().create_timer(0.8).timeout
	_check(_main.picker.visible and get_tree().paused, "clearing a wave opens the picker")
	Controls.joypad_lost.emit()
	_check(_main.menu.visible and not _main.picker.visible, "the menu covers the picker")
	_main._close_menu()
	_check(_main.picker.visible and get_tree().paused, "closing the menu returns to the picker")
	var before := player.upgrades.duplicate()
	await _button(JOY_BUTTON_A)
	_check(player.upgrades != before, "A picks an upgrade")
	_check(_main.wave == 2 and not get_tree().paused, "the next wave starts")
	_main.spawn_timer.stop()


func _test_sound(player: Player) -> void:
	_check(Sfx._streams.values().all(func(s: Variant) -> bool: return s is AudioStream),
			"every sound file loads")
	_check(Sfx.chain_pitch(1) == 1.0 and Sfx.chain_pitch(3) > Sfx.chain_pitch(2),
			"kill pops rise with the chain")
	_check(Sfx.chain_pitch(99) == Sfx.chain_pitch(Sfx.CHAIN_STEPS.size()), "chain pitch has a ceiling")
	player.chain = 0
	player._on_kill()
	player._on_kill()
	_check(player.chain == 2 and Sfx.active_voices() > 0, "kills chain and play a sound")
	await get_tree().create_timer(player.chain_time + 0.3).timeout
	_check(player.chain == 0 and Sfx.active_voices() == 0, "a chain runs out")
	_main.sound_toggle.button_pressed = false
	Sfx.play(&"kill")
	_check(Sfx.active_voices() == 0, "the sound toggle silences effects")
	_main.sound_toggle.button_pressed = true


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
