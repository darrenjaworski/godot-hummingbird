class_name Player
extends CharacterBody2D
## Left stick moves, right stick aims, one button darts. The dart is both the
## dodge and the only attack: it is invulnerable, pierces, and kills refund it.

signal stats_changed
signal died

const RADIUS := 8.0
const MAX_BOUNCES := 4

@export_group("Move")
@export var speed := 150.0
@export var acceleration := 1400.0

@export_group("Dart")
@export var dart_speed := 900.0
@export var dart_time := 0.14
@export var dart_buffer := 0.1
@export var max_charges := 2
@export var recharge_time := 0.9

@export_group("Aim")
## With the right stick centered, aim where the left stick is moving.
## Off: hold the last aimed direction instead.
@export var aim_follows_move := true
## How long a released right stick keeps its aim before following movement.
@export var aim_hold_time := 0.25
@export var assist_range := 160.0
@export_range(0.0, 45.0) var assist_degrees := 14.0

@export_group("Health")
@export var max_health := 3
@export var hurt_invulnerability := 1.0

var aim := Vector2.RIGHT
var health := 0
var charges := 0

var _dart_direction := Vector2.ZERO
var _dart_left := 0.0
var _aim_hold_left := 0.0
var _buffer_left := 0.0
var _recharge_left := 0.0
var _invulnerable_left := 0.0


func _ready() -> void:
	health = max_health
	charges = max_charges


func _physics_process(delta: float) -> void:
	_update_aim(delta)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	_recharge(delta)

	_buffer_left = maxf(_buffer_left - delta, 0.0)
	if Controls.dart_pressed():
		_buffer_left = dart_buffer
	if _buffer_left > 0.0 and charges > 0 and not is_darting():
		_start_dart()

	if is_darting():
		_move_dart(delta)
		_dart_left = maxf(_dart_left - delta, 0.0)
		if not is_darting():
			velocity = _dart_direction * speed
	else:
		velocity = velocity.move_toward(Controls.get_move() * speed, acceleration * delta)
		move_and_slide()
	queue_redraw()


func is_darting() -> bool:
	return _dart_left > 0.0


func take_hit() -> void:
	if is_darting() or _invulnerable_left > 0.0 or health <= 0:
		return
	health -= 1
	_invulnerable_left = hurt_invulnerability
	Feel.rumble(0.6, 1.0, 0.25)
	Feel.shake(8.0)
	Feel.hit_stop(0.09)
	stats_changed.emit()
	if health <= 0:
		died.emit()


## Bends `direction` onto the target closest to it in angle, if one is within
## the cone and range. Otherwise returns `direction` unchanged.
static func assisted_aim(origin: Vector2, direction: Vector2, targets: Array[Vector2],
		max_range: float, max_angle: float) -> Vector2:
	var best := direction
	var best_angle := max_angle
	for target in targets:
		var offset := target - origin
		if offset.is_zero_approx() or offset.length() > max_range:
			continue
		var angle := absf(direction.angle_to(offset))
		if angle <= best_angle:
			best_angle = angle
			best = offset.normalized()
	return best


func _start_dart() -> void:
	var targets: Array[Vector2] = []
	# Assist is for sticks; a mouse is already precise.
	if Controls.using_joypad:
		for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
			targets.append(enemy.global_position)
	_dart_direction = assisted_aim(
			global_position, aim, targets, assist_range, deg_to_rad(assist_degrees))
	_dart_left = dart_time
	_buffer_left = 0.0
	charges -= 1
	Feel.rumble(0.3, 0.0, 0.08)
	stats_changed.emit()


## Moves one tick of the dart, reflecting off walls. Each leg is checked for
## hits separately so a bounce can't skip past an enemy.
func _move_dart(delta: float) -> void:
	var motion := _dart_direction * dart_speed * delta
	for leg in MAX_BOUNCES + 1:
		var from := global_position
		var collision := move_and_collide(motion)
		_hit_enemies_between(from, global_position)
		if collision == null:
			return
		_dart_direction = _dart_direction.bounce(collision.get_normal())
		motion = collision.get_remainder().bounce(collision.get_normal())
		Feel.rumble(0.3, 0.2, 0.06)
		Feel.shake(2.0)


func _update_aim(delta: float) -> void:
	_aim_hold_left = maxf(_aim_hold_left - delta, 0.0)
	var stick := Controls.get_aim(get_global_mouse_position() - global_position)
	if not stick.is_zero_approx():
		aim = stick
		_aim_hold_left = aim_hold_time
	elif aim_follows_move and Controls.using_joypad and _aim_hold_left <= 0.0:
		var move := Controls.get_move()
		if not move.is_zero_approx():
			aim = move.normalized()


func _hit_enemies_between(from: Vector2, to: Vector2) -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		var closest := Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if closest.distance_to(enemy.global_position) > RADIUS + Enemy.RADIUS:
			continue
		if enemy.kill():
			charges = mini(charges + 1, max_charges)
			Feel.rumble(0.4, 0.7, 0.12)
			Feel.shake(4.0)
			Feel.hit_stop(0.05)
			stats_changed.emit()


func _recharge(delta: float) -> void:
	if charges >= max_charges:
		_recharge_left = recharge_time
		return
	_recharge_left -= delta
	if _recharge_left <= 0.0:
		charges += 1
		_recharge_left = recharge_time
		stats_changed.emit()


func _draw() -> void:
	var color := Color("f2e9dc")
	if is_darting():
		color = Color("ffd166")
		draw_line(Vector2.ZERO, -_dart_direction * 36.0, Color(color, 0.4), RADIUS)
	elif _invulnerable_left > 0.0:
		color.a = 0.4
	var side := aim.orthogonal() * RADIUS
	draw_colored_polygon(
			PackedVector2Array([aim * RADIUS * 1.6, side - aim * RADIUS, -side - aim * RADIUS]), color)
	draw_line(aim * 18.0, aim * 34.0, Color(color, 0.35), 1.5)
