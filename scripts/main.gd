extends Node2D
## Runs one roguelite run: waves, upgrade picks, score, HUD, pause and game over.
## Main keeps processing while paused; everything under World stops.

const ARENA := Rect2(16, 28, 608, 316)
const GARDEN := preload("res://assets/sprites/arena.png")
const ENEMY := preload("res://scenes/enemy.tscn")
const WASP := preload("res://scenes/wasp.tscn")
const SHIELDED_ENEMY := preload("res://scenes/shielded_enemy.tscn")

@export var first_wave_size := 5
@export var wave_growth := 2
@export var max_enemies := 5
@export var first_shielded_wave := 2
@export_range(0.0, 1.0) var shielded_chance := 0.3
@export var first_wasp_wave := 3
@export_range(0.0, 1.0) var wasp_chance := 0.2
@export var speed_growth := 0.04
@export var min_spawn_distance := 140.0

var score := 0
var game_over := false
var wave := 0
var picking := false

var _to_spawn := 0
var _alive := 0

@onready var player: Player = $World/Player
@onready var enemies: Node2D = $World/Enemies
@onready var camera: Camera2D = $Camera
@onready var spawn_timer: Timer = $World/SpawnTimer
@onready var clear_timer: Timer = $World/ClearTimer
@onready var picker: Control = $HUD/Picker
@onready var picker_title: Label = $HUD/Picker/Items/Title
@onready var choices: HBoxContainer = $HUD/Picker/Items/Choices
@onready var icons: Control = $HUD/Icons
@onready var wave_label: Label = $HUD/Wave
@onready var score_label: Label = $HUD/Score
@onready var hint: Label = $HUD/Hint
@onready var tutorial: Tutorial = $HUD/Tutorial
@onready var menu: Control = $HUD/Menu
@onready var menu_title: Label = $HUD/Menu/Panel/Items/Title
@onready var resume_button: Button = $HUD/Menu/Panel/Items/Resume
@onready var restart_button: Button = $HUD/Menu/Panel/Items/Restart
@onready var title_button: Button = $HUD/Menu/Panel/Items/ToTitle
@onready var settings: SettingsToggles = $HUD/Menu/Panel/Items/Settings


func _ready() -> void:
	icons.player = player
	player.stats_changed.connect(_update_hud)
	player.died.connect(_on_player_died)
	player.death_finished.connect(_show_game_over)
	Controls.device_changed.connect(_update_hud)
	Controls.joypad_lost.connect(_on_joypad_lost)
	spawn_timer.timeout.connect(spawn_enemy)
	clear_timer.timeout.connect(_open_picker)
	resume_button.pressed.connect(_close_menu)
	restart_button.pressed.connect(_restart)
	title_button.pressed.connect(_quit_to_title)
	if Save.tutorial_done and not Save.replay_tutorial:
		start_wave()
	else:
		hint.hide()
		wave_label.text = "How to play"
		tutorial.finished.connect(_on_tutorial_finished)
		tutorial.start(player, enemies, ARENA)


func _process(_delta: float) -> void:
	camera.offset = Vector2.ZERO if get_tree().paused else Feel.shake_offset()
	if Input.is_action_just_pressed("pause") and not game_over:
		if menu.visible:
			_close_menu()
		else:
			_open_menu("Paused")


func _on_tutorial_finished() -> void:
	Save.tutorial_done = true
	Save.replay_tutorial = false
	Save.save_file()
	player.health = player.max_health
	player.charges = player.max_charges
	start_wave()


func start_wave() -> void:
	wave += 1
	_to_spawn = first_wave_size + wave_growth * (wave - 1)
	spawn_timer.start()
	_update_hud()


func spawn_enemy() -> void:
	# Later waves also allow more enemies at once.
	if _to_spawn <= 0 or _alive >= max_enemies + wave - 1:
		return
	_to_spawn -= 1
	_alive += 1
	var enemy: Enemy = _pick_enemy().instantiate()
	enemy.speed *= 1.0 + speed_growth * (wave - 1)
	enemy.target = player
	enemy.position = _spawn_point()
	enemy.killed.connect(_on_enemy_killed)
	enemies.add_child(enemy)


func _pick_enemy() -> PackedScene:
	var roll := randf()
	if wave >= first_wasp_wave:
		if roll < wasp_chance:
			return WASP
		roll -= wasp_chance
	if wave >= first_shielded_wave and roll < shielded_chance:
		return SHIELDED_ENEMY
	return ENEMY


func _spawn_point() -> Vector2:
	var area := ARENA.grow(-Enemy.RADIUS)
	var point := area.get_center()
	for attempt in 20:
		point = Vector2(
				randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		if point.distance_to(player.position) >= min_spawn_distance:
			break
	return point


func _on_enemy_killed() -> void:
	score += 1
	_alive -= 1
	_update_hud()
	if _to_spawn == 0 and _alive == 0:
		Sfx.play(&"wave_clear")
		spawn_timer.stop()
		clear_timer.start()


func _open_picker() -> void:
	picking = true
	picker_title.text = "Wave %d cleared: pick an upgrade" % wave
	for old in choices.get_children():
		choices.remove_child(old)
		old.queue_free()
	for id: StringName in Upgrades.pick(3, player):
		var info: Array = Upgrades.ALL[id]
		var button := Button.new()
		button.custom_minimum_size = Vector2(170, 110)
		button.text = "%s\n\n%s" % info
		if player.stacks(id) > 0:
			button.text += "\n(have %d)" % player.stacks(id)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(_pick_upgrade.bind(id))
		choices.add_child(button)
	_sync_overlays()


func _pick_upgrade(id: StringName) -> void:
	Sfx.play(&"upgrade")
	player.add_upgrade(id)
	_update_hud()
	picking = false
	_sync_overlays()
	start_wave()


## Shows the right overlay, pauses to match, and keeps focus on a visible button.
func _sync_overlays() -> void:
	picker.visible = picking and not menu.visible
	get_tree().paused = menu.visible or picking
	if menu.visible:
		(restart_button if game_over else resume_button).grab_focus()
	elif picking:
		(choices.get_child(0) as Button).grab_focus()


func _on_player_died() -> void:
	game_over = true
	spawn_timer.stop()
	for enemy: Enemy in enemies.get_children():
		enemy.stand_down()


func _show_game_over() -> void:
	var is_best := Save.record_run(score, wave)
	var note := "New best!" if is_best else "Best score: %d" % Save.best_score
	_open_menu("Wave %d, score %d\n%s" % [wave, score, note])


func _on_joypad_lost() -> void:
	# The game over menu is already on its way after a death.
	if not game_over:
		_open_menu("Controller disconnected")


func _open_menu(title: String) -> void:
	if menu.visible:
		return
	menu_title.text = title
	resume_button.visible = not game_over
	menu.show()
	_sync_overlays()


func _close_menu() -> void:
	menu.hide()
	_sync_overlays()


func _quit_to_title() -> void:
	_record_unfinished_run()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_record_unfinished_run()


## Leaving mid-run still counts towards the best run.
func _record_unfinished_run() -> void:
	if not game_over:
		Save.record_run(score, wave)


func _restart() -> void:
	_record_unfinished_run()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _update_hud() -> void:
	if not tutorial.active:
		wave_label.text = "Wave %d" % wave
	score_label.text = str(score)
	# The hint has done its job after the first dart.
	if player.is_darting():
		hint.hide()
	hint.text = "%s to dart" % Controls.dart_prompt()


func _draw() -> void:
	draw_texture_rect(GARDEN, ARENA, false)
	draw_rect(ARENA, Color("2f5d50"), false, 2.0)
