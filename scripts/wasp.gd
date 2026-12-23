class_name Wasp
extends Enemy
## Stalks, stops to line up a shown path, then charges down it and rests.
## Its stinger deflects head-on darts during the charge, so hit it from the side
## or while it is lining up or resting.

enum State { STALK, AIM, CHARGE, REST }

const STINGER_ARC := 0.6
const WARNING := Color("ef476f")
const GLOW := Color("caf0ff")

@export var charge_range := 170.0
@export var charge_speed := 380.0
@export var aim_time := 0.7
## The path stops following the player this long before the charge.
@export var lock_time := 0.25
@export var charge_time := 0.7
@export var rest_time := 0.9

var state := State.STALK

var _state_left := 0.0


func _move(delta: float) -> void:
	_state_left -= delta
	velocity = Vector2.ZERO
	match state:
		State.STALK:
			facing = global_position.direction_to(target.global_position)
			velocity = facing * speed
			if global_position.distance_to(target.global_position) <= charge_range:
				_enter(State.AIM, aim_time)
				Sfx.play(&"wasp", 1.0, 0.05)
		State.AIM:
			if _state_left > lock_time:
				facing = global_position.direction_to(target.global_position)
			if _state_left <= 0.0:
				_enter(State.CHARGE, charge_time)
		State.CHARGE:
			velocity = facing * charge_speed
			if _state_left <= 0.0:
				_enter(State.REST, rest_time)
		State.REST:
			if _state_left <= 0.0:
				_enter(State.STALK, 0.0)
	move_and_slide()
	if state == State.CHARGE and get_slide_collision_count() > 0:
		_enter(State.REST, rest_time)


func _is_guarded(from: Vector2) -> bool:
	return state == State.CHARGE and global_position.direction_to(from).dot(facing) > STINGER_ARC


func _enter(next: State, seconds: float) -> void:
	state = next
	_state_left = seconds


func _draw() -> void:
	super()
	if target == null:
		return
	if state == State.AIM:
		var locked := _state_left <= lock_time
		draw_line(facing * 14.0, facing * charge_speed * charge_time,
				Color(WARNING, 0.55 if locked else 0.25), 3.0 if locked else 1.5)
	elif state == State.CHARGE:
		# Glows behind the stinger while it can deflect a dart.
		var side := facing.orthogonal() * 3.5
		draw_colored_polygon(
				PackedVector2Array([facing * 8.0 + side, facing * 25.0, facing * 8.0 - side]), GLOW)
