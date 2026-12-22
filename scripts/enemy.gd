class_name Enemy
extends CharacterBody2D
## Fades in as a harmless telegraph, then walks at the player. Shielded enemies
## turn slowly and can only be killed from behind.

signal killed

enum Hit { NONE, KILLED, BLOCKED }

const RADIUS := 9.0

@export var speed := 70.0
@export var spawn_time := 0.7
@export var shielded := false
@export var turn_speed := 1.6

var target: Player
var facing := Vector2.DOWN

var _spawn_left := 0.0
var _dead := false


func _ready() -> void:
	_spawn_left = spawn_time
	add_to_group("enemies")
	if target != null:
		facing = global_position.direction_to(target.global_position)


func _physics_process(delta: float) -> void:
	if _spawn_left > 0.0:
		_spawn_left -= delta
		queue_redraw()
		return
	if target == null:
		return
	if shielded:
		var turn := facing.angle_to(global_position.direction_to(target.global_position))
		facing = facing.rotated(clampf(turn, -turn_speed * delta, turn_speed * delta))
		queue_redraw()
	velocity = global_position.direction_to(target.global_position) * speed
	move_and_slide()
	if global_position.distance_to(target.global_position) < RADIUS + Player.RADIUS:
		target.take_hit()


## Resolves a dart that came from `from`. Kills only once, so one dart can't
## score the same enemy twice.
func take_dart(from: Vector2) -> Hit:
	if _dead:
		return Hit.NONE
	if shielded and (from - global_position).dot(facing) > 0.0:
		return Hit.BLOCKED
	_dead = true
	killed.emit()
	queue_free()
	return Hit.KILLED


func _draw() -> void:
	var color := Color("ef476f")
	if _spawn_left > 0.0:
		draw_arc(Vector2.ZERO, RADIUS + _spawn_left * 14.0, 0.0, TAU, 24, Color(color, 0.6), 1.5)
	else:
		draw_circle(Vector2.ZERO, RADIUS, color)
	if shielded:
		var angle := facing.angle()
		draw_arc(Vector2.ZERO, RADIUS + 3.0, angle - PI / 2, angle + PI / 2, 16, Color("8ecae6"), 3.0)
