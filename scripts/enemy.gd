class_name Enemy
extends CharacterBody2D
## Fades in as a harmless telegraph, then walks at the player. Shielded enemies
## turn slowly and can only be killed from behind.

signal killed

enum Hit { NONE, KILLED, BLOCKED, WOUNDED }

const RADIUS := 9.0

@export var speed := 70.0
@export var spawn_time := 0.7
## Size for darts and touching. Keep the collision shape in step.
@export var radius := RADIUS
@export var shielded := false
## Practice enemies in the tutorial can touch the player without hurting.
@export var harmless := false
@export var turn_speed := 1.6

var target: Player
var facing := Vector2.DOWN

@onready var sprite: Sprite2D = $Sprite

var _spawn_left := 0.0
var _dead := false


func _ready() -> void:
	_spawn_left = spawn_time
	add_to_group("enemies")
	if target != null:
		facing = global_position.direction_to(target.global_position)
	_update_look()


func _physics_process(delta: float) -> void:
	if _spawn_left > 0.0:
		_spawn_left -= delta
		_update_look()
		return
	if target == null:
		return
	_move(delta)
	_update_look()
	# A killing blow during _move stands everyone down.
	if target == null:
		return
	if not harmless and _touch_hurts() \
			and global_position.distance_to(target.global_position) < radius + Player.RADIUS:
		target.take_hit()


## Walks at the player. Other enemy types override this.
func _move(delta: float) -> void:
	var wanted := global_position.direction_to(target.global_position)
	if shielded:
		var turn := facing.angle_to(wanted)
		facing = facing.rotated(clampf(turn, -turn_speed * delta, turn_speed * delta))
	else:
		facing = wanted
	velocity = global_position.direction_to(target.global_position) * speed
	move_and_slide()


## Whether bumping into it costs a flower right now.
func _touch_hurts() -> bool:
	return true


## The direction a deflected dart bounces off.
func block_normal(_from: Vector2) -> Vector2:
	return facing


## Whether a dart coming from `from` would be deflected.
func _is_guarded(from: Vector2) -> bool:
	return shielded and (from - global_position).dot(facing) > 0.0


## Stops where it is once there is no one left to chase.
func stand_down() -> void:
	target = null
	queue_redraw()


func is_spawning() -> bool:
	return _spawn_left > 0.0


## Resolves a dart that came from `from`. Kills only once, so one dart can't
## score the same enemy twice.
func take_dart(from: Vector2) -> Hit:
	if _dead:
		return Hit.NONE
	if _is_guarded(from):
		return Hit.BLOCKED
	_dead = true
	killed.emit()
	queue_free()
	return Hit.KILLED


func _update_look() -> void:
	sprite.rotation = facing.angle()
	sprite.modulate.a = 0.35 if _spawn_left > 0.0 else 1.0
	queue_redraw()


func _draw() -> void:
	if _spawn_left > 0.0:
		draw_arc(Vector2.ZERO, radius + _spawn_left * 14.0, 0.0, TAU, 24, Color("ef476f", 0.6), 1.5)
	if shielded:
		var angle := facing.angle()
		draw_arc(Vector2.ZERO, radius + 3.0, angle - PI / 2, angle + PI / 2, 16, Color("8ecae6"), 3.0)
