class_name Wasp
extends Enemy
## Stalks, stops to line up a shown path, then charges down it and rests.
## Its stinger deflects head-on darts during the charge, so hit it from the side
## or while it is lining up or resting.

enum State { STALK, AIM, CHARGE, REST }

const STINGER_ARC := 0.6
const BODY := Color("ef476f")
const STRIPE := Color("5c0f2e")
const WING := Color(0.75, 0.88, 0.95, 0.55)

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
	var alpha := 0.35 if is_spawning() else 1.0
	if state == State.AIM:
		var locked := _state_left <= lock_time
		draw_line(facing * 14.0, facing * charge_speed * charge_time,
				Color(BODY, 0.55 if locked else 0.25), 3.0 if locked else 1.5)
	draw_set_transform(Vector2.ZERO, facing.angle())
	var spread := 0.5 if state == State.CHARGE else 1.0
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(2.0, 2.0 * side), Vector2(-3.0, 12.0 * spread * side),
			Vector2(-9.0, 11.0 * spread * side), Vector2(-5.0, 2.0 * side),
		]), Color(WING, WING.a * alpha))
	var body := PackedVector2Array()
	for i in 16:
		body.append(Vector2.from_angle(TAU * i / 16.0) * Vector2(10.0, 5.6))
	draw_colored_polygon(body, Color(BODY, alpha))
	for x: float in [-5.5, -1.5]:
		var half := 5.0 * sqrt(1.0 - pow(x / 10.0, 2.0))
		draw_line(Vector2(x, -half), Vector2(x, half), Color(STRIPE, alpha), 2.0)
	draw_circle(Vector2(6.0, 0.0), 4.2, Color(STRIPE, alpha))
	# The stinger points forward, and glows when it can deflect a dart.
	draw_colored_polygon(PackedVector2Array([Vector2(9.0, -2.0), Vector2(17.0, 0.0), Vector2(9.0, 2.0)]),
			Color(Color("caf0ff") if state == State.CHARGE else STRIPE, alpha))
	draw_set_transform(Vector2.ZERO)
