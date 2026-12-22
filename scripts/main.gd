extends Node2D
## Runs one arena: spawning, score, HUD, pause and game over.
## Main keeps processing while paused; everything under World stops.

const ARENA := Rect2(16, 28, 608, 316)
const ENEMY := preload("res://scenes/enemy.tscn")

@export var max_enemies := 5
@export var min_spawn_distance := 140.0

var score := 0
var game_over := false

@onready var player: Player = $World/Player
@onready var enemies: Node2D = $World/Enemies
@onready var camera: Camera2D = $Camera
@onready var stats: Label = $HUD/Stats
@onready var hint: Label = $HUD/Hint
@onready var menu: Control = $HUD/Menu
@onready var menu_title: Label = $HUD/Menu/Panel/Items/Title
@onready var resume_button: Button = $HUD/Menu/Panel/Items/Resume
@onready var restart_button: Button = $HUD/Menu/Panel/Items/Restart
@onready var rumble_toggle: CheckButton = $HUD/Menu/Panel/Items/Rumble
@onready var shake_toggle: CheckButton = $HUD/Menu/Panel/Items/Shake


func _ready() -> void:
	player.stats_changed.connect(_update_hud)
	player.died.connect(_on_player_died)
	Controls.device_changed.connect(_update_hud)
	Controls.joypad_lost.connect(_open_menu.bind("Controller disconnected"))
	$World/SpawnTimer.timeout.connect(spawn_enemy)
	resume_button.pressed.connect(_close_menu)
	restart_button.pressed.connect(_restart)
	rumble_toggle.button_pressed = Feel.rumble_enabled
	shake_toggle.button_pressed = Feel.shake_enabled
	rumble_toggle.toggled.connect(func(on: bool) -> void: Feel.rumble_enabled = on)
	shake_toggle.toggled.connect(func(on: bool) -> void: Feel.shake_enabled = on)
	_update_hud()


func _process(_delta: float) -> void:
	camera.offset = Vector2.ZERO if get_tree().paused else Feel.shake_offset()
	if Input.is_action_just_pressed("pause") and not game_over:
		if menu.visible:
			_close_menu()
		else:
			_open_menu("Paused")


func spawn_enemy() -> void:
	if enemies.get_child_count() >= max_enemies:
		return
	var enemy: Enemy = ENEMY.instantiate()
	enemy.target = player
	enemy.position = _spawn_point()
	enemy.killed.connect(_on_enemy_killed)
	enemies.add_child(enemy)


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
	_update_hud()


func _on_player_died() -> void:
	game_over = true
	_open_menu("Game over: %d" % score)


func _open_menu(title: String) -> void:
	# A disconnect after death must not replace the game over screen.
	if menu.visible:
		return
	get_tree().paused = true
	menu_title.text = title
	resume_button.visible = not game_over
	menu.show()
	(restart_button if game_over else resume_button).grab_focus()


func _close_menu() -> void:
	menu.hide()
	get_tree().paused = false


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _update_hud() -> void:
	stats.text = "Health %d   Darts %d   Score %d" % [player.health, player.charges, score]
	hint.text = "%s to dart" % Controls.dart_prompt()


func _draw() -> void:
	draw_rect(ARENA, Color("22223b"))
	draw_rect(ARENA, Color("4a4e69"), false, 2.0)
