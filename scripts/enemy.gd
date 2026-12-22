class_name Enemy
extends CharacterBody2D
## Chaser: fades in as a harmless telegraph, then walks at the player.

signal killed

const RADIUS := 9.0

@export var speed := 70.0
@export var spawn_time := 0.7

var target: Player

var _spawn_left := 0.0
var _dead := false


func _ready() -> void:
	_spawn_left = spawn_time
	add_to_group("enemies")


func _physics_process(delta: float) -> void:
	if _spawn_left > 0.0:
		_spawn_left -= delta
		queue_redraw()
		return
	if target == null:
		return
	velocity = global_position.direction_to(target.global_position) * speed
	move_and_slide()
	if global_position.distance_to(target.global_position) < RADIUS + Player.RADIUS:
		target.take_hit()


## Returns true only the first time, so one dart can't score a kill twice.
func kill() -> bool:
	if _dead:
		return false
	_dead = true
	killed.emit()
	queue_free()
	return true


func _draw() -> void:
	var color := Color("ef476f")
	if _spawn_left > 0.0:
		draw_arc(Vector2.ZERO, RADIUS + _spawn_left * 14.0, 0.0, TAU, 24, Color(color, 0.6), 1.5)
	else:
		draw_circle(Vector2.ZERO, RADIUS, color)
