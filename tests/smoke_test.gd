extends Node
## Headless smoke test: godot --headless --path . res://tests/smoke_test.tscn
## Drives the real main scene with synthetic gamepad events.

var _failures := 0
var _main: Node


func _ready() -> void:
	Save.path = "user://test_save.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.load_file()
	Save.tutorial_done = true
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
	await _test_wasp(player)
	await _test_new_upgrades(player)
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
	_check(_main.game_over and player.bird.dead and not _main.menu.visible, "death plays out before the menu")
	var fell_at := player.position
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await _button(JOY_BUTTON_START)
	_check(player.position == fell_at and not _main.menu.visible, "a dead bird ignores the controls")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await get_tree().create_timer(player.death_time + 0.4).timeout
	_check(_main.menu.visible and _main.restart_button.has_focus(), "then restart is offered")
	_check(is_equal_approx(Engine.time_scale, 1.0), "and time is back to normal")
	await _test_save_and_title()
	await _test_tutorial()

	Music.stop()
	Sfx.stop()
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


func _test_wasp(player: Player) -> void:
	var wasp: Wasp = load("res://scenes/wasp.tscn").instantiate()
	wasp.position = Vector2(200, 180)
	wasp.target = player
	wasp.spawn_time = 0.0
	player.position = Vector2(320, 180)
	_main.enemies.add_child(wasp)
	await _frames(3)
	_check(wasp.state == Wasp.State.AIM, "a wasp in range lines up")
	player.position = Vector2(320, 300)
	await get_tree().create_timer(wasp.aim_time - wasp.lock_time + 0.1).timeout
	var path := wasp.facing
	player.position = Vector2(500, 60)
	await get_tree().create_timer(wasp.lock_time).timeout
	_check(wasp.state == Wasp.State.CHARGE and wasp.facing == path, "it charges down the locked path")
	var ahead := wasp.position + path * 30.0
	_check(wasp.take_dart(ahead) == Enemy.Hit.BLOCKED, "its stinger deflects a head-on dart")
	await get_tree().create_timer(wasp.charge_time).timeout
	_check(wasp.state == Wasp.State.REST, "it rests after a charge")
	_check(wasp.take_dart(wasp.position + wasp.facing * 30.0) == Enemy.Hit.KILLED,
			"a resting wasp can be hit from anywhere")


func _test_new_upgrades(player: Player) -> void:
	player.health = player.max_health
	_check(not Upgrades.is_useful(Upgrades.NECTAR, player), "Nectar is only offered when hurt")
	player.health = 1
	player.add_upgrade(Upgrades.NECTAR)
	_check(player.health == 2, "Nectar restores a flower")

	var recharge := player._recharge_duration()
	player.add_upgrade(Upgrades.LONG_NEEDLE)
	_check(player._recharge_duration() > recharge, "Long Needle slows recharging")

	player.charges = 0
	_check(not player._can_pay_for_dart(), "no darts means no dart")
	player.add_upgrade(Upgrades.OVERREACH)
	player._start_dart()
	_check(player.health == 1 and player._dart_left > player.dart_time, "Overreach pays with a flower")
	player._on_kill()
	_check(player.health == 2, "an Overreach kill pays it back")
	player._dart_left = 0.0
	player.charges = 0
	player.health = 1
	_check(not player._can_pay_for_dart(), "Overreach never spends the last flower")
	player.health = player.max_health

	player.add_upgrade(Upgrades.AFTERIMAGE)
	player._trail.append([Vector2(100, 100), Vector2(200, 100), player.afterimage_time])
	var moth: Enemy = load("res://scenes/enemy.tscn").instantiate()
	moth.position = Vector2(150, 105)
	_main.enemies.add_child(moth)
	await _frames(3)
	_check(not is_instance_valid(moth), "Afterimage kills what touches the path")
	await get_tree().create_timer(player.afterimage_time + 0.2).timeout
	_check(player._trail.is_empty(), "the afterimage fades")


func _test_wave_loop(player: Player) -> void:
	player.health = player.max_health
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
	await _frames(20)
	_check(Music.is_playing() and Music.intensity > 0.0, "a chain brings in the percussion")
	_check(player.chain == 2 and Sfx.active_voices() > 0, "kills chain and play a sound")
	await get_tree().create_timer(player.chain_time + 0.3).timeout
	_check(player.chain == 0 and Sfx.active_voices() == 0, "a chain runs out")
	_check(is_zero_approx(Sfx.level_db(Sfx.DEFAULT_LEVEL)) and Sfx.level_db(1) < Sfx.level_db(2)
			and Sfx.level_db(9) < Sfx.level_db(10), "each volume step is louder")
	await get_tree().create_timer(0.4).timeout
	_main.settings.sound.value = 0
	Sfx.play(&"kill")
	_check(Sfx.active_voices() == 0 and not Sfx.ambience_playing(), "sound level 0 is silent, ambience included")
	_main.settings.sound.value = 3
	_check(Sfx.level == 3 and Sfx.active_voices() == 1, "changing the sound level plays a sample")
	_check(Sfx.ambience_playing(), "and brings the ambience back")
	_main.settings.music.value = 0
	_check(not Music.is_playing(), "music level 0 stops the music")
	_main.settings.music.value = 6
	_check(Music.is_playing(), "and raising it starts it again")
	_main._open_menu("Paused")
	_main.settings.music.grab_focus()
	await _button(JOY_BUTTON_DPAD_RIGHT)
	_check(Music.level == 7, "the D-pad moves a slider")
	_main._close_menu()


func _test_tutorial() -> void:
	_main.free()
	Save.tutorial_done = false
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	var lesson: Tutorial = _main.tutorial
	var player: Player = _main.player
	_check(lesson.active and _main.wave == 0 and _main.spawn_timer.is_stopped(), "a first run starts with the tutorial")

	_axis(JOY_AXIS_LEFT_X, 1.0)
	await get_tree().create_timer(1.5).timeout
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_check(lesson.step == Tutorial.Step.AIM, "moving finishes the first step")
	_axis(JOY_AXIS_RIGHT_X, -1.0)
	await get_tree().create_timer(1.3).timeout
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	_check(lesson.step == Tutorial.Step.DART, "aiming finishes the second")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await get_tree().create_timer(0.9).timeout
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_check(lesson.step == Tutorial.Step.FEATHERS, "darting leads to what the feathers mean")
	await get_tree().create_timer(Tutorial.READ_SECONDS + 0.5).timeout
	_check(lesson.step == Tutorial.Step.KILL and _main.enemies.get_child_count() == 1, "then brings a practice moth")
	var moth: Enemy = _main.enemies.get_child(0)
	moth.spawn_time = 0.0
	moth._spawn_left = 0.0
	moth.position = player.position
	await _frames(5)
	_check(player.health == player.max_health, "practice enemies don't hurt")
	moth.take_dart(moth.position)
	await get_tree().create_timer(0.9).timeout
	_check(lesson.step == Tutorial.Step.REFUND and _main.score == 0, "killing it moves on without scoring")
	await get_tree().create_timer(Tutorial.READ_SECONDS + 0.5).timeout
	_check(lesson.step == Tutorial.Step.HEALTH, "then the flowers are explained")

	_button_down(JOY_BUTTON_B, true)
	await get_tree().create_timer(0.3).timeout
	_button_down(JOY_BUTTON_B, false)
	await get_tree().create_timer(0.8).timeout
	_check(lesson.active, "a short press doesn't skip")
	_button_down(JOY_BUTTON_B, true)
	await get_tree().create_timer(1.0).timeout
	_button_down(JOY_BUTTON_B, false)
	_check(not lesson.active and Save.tutorial_done and _main.wave == 1, "holding the button skips to wave 1")
	DirAccess.remove_absolute(Save.path)


func _test_save_and_title() -> void:
	_check(Save.best_score == _main.score and Save.best_score > 0, "death records the best run")
	_check(not Save.record_run(0, 1), "a worse run is not a new best")
	_main.game_over = false
	_main.score = Save.best_score + 5
	_main._record_unfinished_run()
	_check(Save.best_score == _main.score, "leaving mid-run keeps a record score")
	_main.settings.shake.button_pressed = false
	var best := Save.best_score
	Save.best_score = 0
	Feel.shake_enabled = true
	Sfx.level = 9
	Save.load_file()
	_check(Save.best_score == best and not Feel.shake_enabled and Sfx.level == 3, "the best run and settings survive a reload")
	DirAccess.remove_absolute(Save.path)

	get_tree().paused = false
	var title: Control = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await _frames(2)
	_check(title.play_button.has_focus() and title.best.visible, "the title focuses Play and shows the best run")
	var stops: Array[Control] = [title.play_button]
	for i in 6:
		await _button(JOY_BUTTON_DPAD_DOWN)
		stops.append(get_viewport().gui_get_focus_owner())
	var toggles: SettingsToggles = title.get_node("Menu/Settings")
	_check(stops == ([title.play_button, title.how_button, toggles.sound, toggles.music,
			toggles.rumble, toggles.shake, title.quit_button] as Array[Control]),
			"pressing down visits every title item in order")
	title.queue_free()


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
		_button_down(button, pressed)
		await _frames(1)


func _button_down(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
