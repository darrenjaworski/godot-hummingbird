extends Node
## Headless test of the mantis fight and the end of a run. See tests/run.sh.

var _failures := 0
var _main: Node


func _ready() -> void:
	Save.path = "user://test_boss.cfg"
	DirAccess.remove_absolute(Save.path)
	Save.load_file()
	Save.tutorial_done = true
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	var player: Player = _main.player
	_main.wave = _main.boss_wave - 1
	_main._open_picker()
	_check("mantis" in _main.picker_title.text, "the picker warns that the mantis is next")
	_main._pick_upgrade(Upgrades.SLIPSTREAM)
	_main.spawn_timer.stop()
	var boss: Mantis = _main.boss
	_check(boss != null and _main.boss_bar.visible and _main._alive == 1, "the mantis arrives on its wave")
	boss._spawn_left = 0.0

	await _test_sweep(player, boss)
	await _test_armor(player, boss)
	await _test_moths()
	await _test_victory(player, boss)
	await _test_killing_sweep()

	Music.stop()
	Sfx.stop()
	DirAccess.remove_absolute(Save.path)
	await get_tree().create_timer(0.6).timeout
	print("ALL TESTS PASSED" if _failures == 0 else "%d FAILED" % _failures)
	get_tree().quit(mini(_failures, 1))


func _test_sweep(player: Player, boss: Mantis) -> void:
	_place(player, boss, Vector2(60, 0))
	await _frames(2)
	_check(boss.state == Mantis.State.AIM, "it lines up a sweep when close")
	await get_tree().create_timer(boss.aim_time + boss.sweep_time * 0.5).timeout
	await get_tree().create_timer(boss.sweep_time + 0.2).timeout
	_check(player.health == player.max_health - 1, "standing in the arc costs one flower")
	_check(boss.state == Mantis.State.OPEN, "then its back opens")

	player.health = player.max_health
	player._invulnerable_left = 0.0
	_place(player, boss, Vector2(60, 0))
	boss._enter(Mantis.State.SWEEP, boss.sweep_time)
	boss._claw_angle = -boss.sweep_arc * boss._sweep_side
	player.position = boss.position + Vector2(-60, 0)
	await get_tree().create_timer(boss.sweep_time + 0.1).timeout
	_check(player.health == player.max_health, "behind it is safe")


func _test_armor(player: Player, boss: Mantis) -> void:
	_place(player, boss, Vector2(-70, 0))
	boss.set_physics_process(false)
	boss.state = Mantis.State.AIM
	await _dart(player, Vector2.RIGHT)
	_check(boss.health == boss.max_health and player.position.x < boss.position.x,
			"a closed back deflects the dart")

	_place(player, boss, Vector2(70, 0))
	boss.state = Mantis.State.OPEN
	await _dart(player, Vector2.LEFT)
	_check(boss.health == boss.max_health, "its front deflects even while open")

	_place(player, boss, Vector2(-70, 0))
	boss._hits_left = 2
	boss.state = Mantis.State.OPEN
	# The dart below is started directly, so nothing is spent.
	player.charges = 0
	player._recharge_left = player.recharge_time
	await _dart(player, Vector2.RIGHT)
	_check(boss.health == boss.max_health - 1, "one dart into the open back hurts it once")
	_check(player.charges == 1, "and refunds the dart")

	boss._hurt_left = 0.0
	boss.take_dart(boss.position + Vector2(-30, 0))
	_check(boss.state == Mantis.State.STALK, "it closes after two hits")
	boss.health = boss.max_health / 2
	_check(boss.is_angry(), "half health makes it angry")
	boss.set_physics_process(true)
	boss._hurt_left = 0.0
	_place(player, boss, Vector2(60, 0))
	await _frames(2)
	_check(boss._sweeps_left == 2, "an angry mantis sweeps twice")
	boss.set_physics_process(false)


func _test_moths() -> void:
	for i in 5:
		_main.spawn_enemy()
	_check(_main._alive == 1 + _main.boss_moths, "only a few moths join the fight")
	_check(_main.enemies.get_children().all(func(e: Enemy) -> bool: return e is Mantis or not (e is Wasp or e.shielded)),
			"and they are plain moths")
	_main.enemies.get_child(-1).take_dart(Vector2.ZERO)
	_check(_main.clear_timer.is_stopped(), "killing a moth doesn't end the fight")


func _test_victory(player: Player, boss: Mantis) -> void:
	player.position = Vector2(60, 60)
	var score: int = _main.score
	boss.health = 1
	boss._hurt_left = 0.0
	boss.state = Mantis.State.OPEN
	_check(boss.take_dart(boss.position - boss.facing * 30.0) == Enemy.Hit.KILLED, "the last hit kills it")
	_check(_main.score == score + _main.boss_score and not _main.boss_bar.visible, "it is worth extra points")
	await _frames(2)
	_check(_main.enemies.get_child_count() == 0, "the moths leave with it")
	await get_tree().create_timer(1.6).timeout
	_check(_main.menu.visible and "beat" in _main.menu_title.text and get_tree().paused, "winning is announced")
	_check(_main.resume_button.text == "Keep going" and _main.resume_button.has_focus(), "with the choice to keep going")
	_check(Save.best_wave == _main.boss_wave, "the win is recorded")
	_check(not _main.settings.visible, "the victory menu stays short")
	_main.resume_button.pressed.emit()
	_check(_main.picker.visible and _main.resume_button.text == "Resume", "keeping going offers an upgrade")
	_main._pick_upgrade(Upgrades.SLIPSTREAM)
	_check(_main.wave == _main.boss_wave + 1 and _main.boss == null and _main._to_spawn > 0
			and is_equal_approx(_main.spawn_timer.wait_time, 1.0), "then normal waves continue")
	_main.spawn_timer.stop()


func _test_killing_sweep() -> void:
	_main.free()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_main._jump_to_wave(_main.boss_wave)
	_main.spawn_timer.stop()
	var player: Player = _main.player
	var boss: Mantis = _main.boss
	boss._spawn_left = 0.0
	player.health = 1
	_place(player, boss, Vector2(60, 0))
	await get_tree().create_timer(boss.aim_time + boss.sweep_time + 0.5).timeout
	_check(_main.game_over and boss.target == null, "a sweep can end the run, and the mantis stands down")
	var best := Save.best_score
	await get_tree().create_timer(player.death_time + 0.3).timeout
	_check(_main.menu.visible and Save.best_score == best and "Practice" in _main.menu_title.text,
			"jumping to a wave never counts as a best run")
	get_tree().paused = false


## Puts the mantis mid-arena facing right, with the player at an offset from it.
func _place(player: Player, boss: Mantis, offset: Vector2) -> void:
	boss.position = Vector2(320, 180)
	boss.facing = Vector2.RIGHT
	boss._enter(Mantis.State.STALK, 0.0)
	boss._hurt_left = 0.0
	player.position = boss.position + offset
	player.velocity = Vector2.ZERO


func _dart(player: Player, direction: Vector2) -> void:
	player._dart_direction = direction
	player._dart_left = player.dart_time
	player._dart_bounces = 0
	player._already_hit.clear()
	await get_tree().create_timer(0.3).timeout


func _check(ok: bool, what: String) -> void:
	print("ok: " if ok else "FAIL: ", what)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
