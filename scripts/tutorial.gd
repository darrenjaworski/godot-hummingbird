class_name Tutorial
extends Control
## Playable lesson before the first run. Each step waits for the player to do
## the thing it describes. Practice enemies can't hurt. Hold one button to skip.

signal finished

enum Step { MOVE, AIM, DART, FEATHERS, KILL, REFUND, HEALTH, BEETLE, WASP, READY }

## Steps that only need reading.
const READING := [Step.FEATHERS, Step.REFUND, Step.HEALTH]

const ENEMIES := {
	Step.KILL: preload("res://scenes/enemy.tscn"),
	Step.BEETLE: preload("res://scenes/shielded_enemy.tscn"),
	Step.WASP: preload("res://scenes/wasp.tscn"),
}
const MOVE_DISTANCE := 90.0
const AIM_SECONDS := 0.5
const READ_SECONDS := 4.0
const READY_SECONDS := 2.2
const PRAISE_SECONDS := 0.6
const SKIP_SECONDS := 0.8
const SPAWN_DISTANCE := 150.0
const TEXT_COLOR := Color("fdeccb")
const DONE_COLOR := Color("ffd166")

var step := Step.MOVE
var active := false

var _player: Player
var _enemies: Node2D
var _arena: Rect2
var _icons: Control
var _time := 0.0
var _progress := 0.0
var _praise_left := 0.0
var _skip_held := 0.0

@onready var prompt: Label = $Prompt
@onready var skip_label: Label = $Skip


func start(player: Player, enemies: Node2D, arena: Rect2, icons: Control) -> void:
	_icons = icons
	_player = player
	_enemies = enemies
	_arena = arena
	active = true
	show()
	_enter(Step.MOVE)


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	_skip_held = _skip_held + delta if Controls.skip_held() else 0.0
	queue_redraw()
	if _skip_held >= SKIP_SECONDS:
		_finish()
		return
	prompt.text = _text()
	skip_label.text = "Hold %s to skip" % Controls.skip_prompt()
	if _praise_left > 0.0:
		_praise_left -= delta
		if _praise_left <= 0.0:
			if step == Step.READY:
				_finish()
			else:
				_enter(step + 1 as Step)
	elif _is_done(delta):
		_praise_left = PRAISE_SECONDS
		prompt.add_theme_color_override("font_color", DONE_COLOR)
		if step not in READING and step != Step.READY:
			Sfx.play(&"upgrade")


func _enter(next: Step) -> void:
	step = next
	_progress = 0.0
	prompt.add_theme_color_override("font_color", TEXT_COLOR)
	if step in ENEMIES:
		var enemy: Enemy = ENEMIES[step].instantiate()
		enemy.harmless = true
		enemy.target = _player
		enemy.position = _spawn_point()
		enemy.killed.connect(func() -> void: _progress = 1.0)
		_enemies.add_child(enemy)


func _text() -> String:
	match step:
		Step.MOVE:
			return "%s to move" % Controls.move_prompt()
		Step.AIM:
			return "%s to aim" % Controls.aim_prompt()
		Step.DART:
			return "%s to dart where you aim" % Controls.dart_prompt()
		Step.KILL:
			return "Nothing can hurt you while you dart.\nDart through the moth!"
		Step.FEATHERS:
			return "Feathers are your darts. Each dart uses one,\nand it grows back in about a second."
		Step.REFUND:
			return "A kill gives your feather straight back,\nso keep darting from one to the next!"
		Step.HEALTH:
			return "Flowers are your health. Every hit costs one.\nLose all three and the run is over."
		Step.BEETLE:
			return "Beetles are armored in front.\nDart in from behind."
		Step.WASP:
			return "Wasps charge along the red line.\nSidestep, then strike."
	return "Clear waves, pick upgrades, stay alive.\nGood luck!"


func _is_done(delta: float) -> bool:
	match step:
		Step.MOVE:
			_progress += _player.velocity.length() * delta
			return _progress >= MOVE_DISTANCE
		Step.AIM:
			if Controls.is_aiming():
				_progress += delta
			return _progress >= AIM_SECONDS
		Step.DART:
			return _player.is_darting()
		Step.FEATHERS, Step.REFUND, Step.HEALTH:
			_progress += delta
			return _progress >= READ_SECONDS
		Step.READY:
			_progress += delta
			return _progress >= READY_SECONDS
	# Enemy steps finish when the enemy is killed.
	return _progress >= 1.0


## Beside the player, on the side with more room, clear of the text above and below.
func _spawn_point() -> Vector2:
	var center := _arena.get_center()
	var side := -1.0 if _player.position.x > center.x else 1.0
	return Vector2(_player.position.x + side * SPAWN_DISTANCE, center.y)


func _finish() -> void:
	active = false
	hide()
	for enemy in _enemies.get_children():
		enemy.queue_free()
	finished.emit()


func _draw() -> void:
	var box := prompt.get_rect().grow_individual(4.0, 5.0, 4.0, 5.0)
	draw_style_box(_panel(), box)
	if step == Step.FEATHERS or step == Step.REFUND:
		_point_at(_icons.darts_rect(), box)
	elif step == Step.HEALTH:
		_point_at(_icons.health_rect(), box)
	# The ring beside the skip label fills while the button is held.
	var center := Vector2(skip_label.position.x - 12.0, skip_label.get_rect().get_center().y)
	draw_arc(center, 6.0, 0.0, TAU, 24, Color(TEXT_COLOR, 0.3), 2.0, true)
	if _skip_held > 0.0:
		draw_arc(center, 6.0, -PI / 2, -PI / 2 + TAU * _skip_held / SKIP_SECONDS, 24, DONE_COLOR, 2.5, true)


## A pulsing frame around part of the HUD, joined to the text about it.
func _point_at(target: Rect2, box: Rect2) -> void:
	var color := Color(DONE_COLOR, 0.65 + 0.35 * sin(_time * 6.0))
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = color
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(6)
	draw_style_box(frame, target)
	var below := Vector2(target.get_center().x, target.end.y)
	var turn := Vector2(below.x, box.get_center().y)
	draw_polyline(PackedVector2Array([below, turn, Vector2(box.position.x, turn.y)]), color, 2.0)


func _panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.09, 0.12, 0.72)
	style.set_corner_radius_all(8)
	return style
