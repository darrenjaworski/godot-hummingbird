class_name Mantis
extends Enemy
## The boss. Armored all round while it stalks and sweeps its claws in a wide,
## shown arc. After sweeping it rests with its back open: only then, and only
## from behind, does a dart hurt it. Below half health it sweeps twice.
## Drawn in code until it has art.

signal wounded

enum State { STALK, AIM, SWEEP, OPEN }

const WARNING := Color("ef476f")
const BODY := Color("7cb518")
const SHELL := Color("4f772d")
const CLAW := Color("d9ed92")
const WEAK_SPOT := Color("ffd166")

@export var max_health := 6
## How far the claws reach, and half the angle they cover.
@export var reach := 92.0
@export var sweep_arc := 1.3
@export var attack_range := 74.0
@export var aim_time := 0.85
## The second sweep below half health comes faster.
@export var second_aim_time := 0.55
## The arc stops following the player this long before the sweep.
@export var lock_time := 0.3
@export var sweep_time := 0.22
@export var open_time := 1.8
## It closes up early after this many hits in one opening.
@export var hits_per_opening := 2
## Stops one dart, or its afterimage, from hitting several times.
@export var hurt_time := 0.3

var state := State.STALK
var health := 0

var _state_left := 0.0
var _hurt_left := 0.0
var _hits_left := 0
var _sweeps_left := 0
var _sweep_side := 1.0
var _claw_angle := 0.0


func _ready() -> void:
	health = max_health
	super()


func is_angry() -> bool:
	return health * 2 <= max_health


func _move(delta: float) -> void:
	_state_left -= delta
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	velocity = Vector2.ZERO
	match state:
		State.STALK:
			_turn(delta)
			velocity = global_position.direction_to(target.global_position) * speed
			if global_position.distance_to(target.global_position) <= attack_range:
				_sweeps_left = 2 if is_angry() else 1
				_aim(aim_time)
		State.AIM:
			if _state_left > lock_time:
				_turn(delta)
			if _state_left <= 0.0:
				_enter(State.SWEEP, sweep_time)
				_claw_angle = -sweep_arc * _sweep_side
				Sfx.play(&"dart", 0.55)
		State.SWEEP:
			_sweep()
			if _state_left <= 0.0:
				_sweeps_left -= 1
				_sweep_side = -_sweep_side
				if _sweeps_left > 0:
					_aim(second_aim_time)
				else:
					_hits_left = hits_per_opening
					_enter(State.OPEN, open_time)
		State.OPEN:
			if _state_left <= 0.0:
				_enter(State.STALK, 0.0)
	move_and_slide()


func _turn(delta: float) -> void:
	var turn := facing.angle_to(global_position.direction_to(target.global_position))
	facing = facing.rotated(clampf(turn, -turn_speed * delta, turn_speed * delta))


func _aim(seconds: float) -> void:
	_enter(State.AIM, seconds)
	Sfx.play(&"wasp", 0.6)


## Moves the claws and hits the player if they were in the slice just crossed.
func _sweep() -> void:
	var before := _claw_angle
	var progress := clampf(1.0 - _state_left / sweep_time, 0.0, 1.0)
	_claw_angle = lerpf(-sweep_arc, sweep_arc, progress) * _sweep_side
	if harmless:
		return
	var offset := target.global_position - global_position
	var angle := facing.angle_to(offset)
	if offset.length() <= reach + Player.RADIUS \
			and angle >= minf(before, _claw_angle) and angle <= maxf(before, _claw_angle):
		target.take_hit()


func _enter(next: State, seconds: float) -> void:
	state = next
	_state_left = seconds


## Lets a dart end on top of it without punishing the hit it just landed.
func _touch_hurts() -> bool:
	return state != State.OPEN and _hurt_left <= 0.0


func _is_guarded(from: Vector2) -> bool:
	return state != State.OPEN or global_position.direction_to(from).dot(facing) > 0.0


func block_normal(from: Vector2) -> Vector2:
	return global_position.direction_to(from)


func take_dart(from: Vector2) -> Hit:
	if _dead or _hurt_left > 0.0:
		return Hit.NONE
	if _is_guarded(from):
		return Hit.BLOCKED
	if health <= 1:
		health = 0
		wounded.emit()
		return super(from)
	health -= 1
	_hurt_left = hurt_time
	_hits_left -= 1
	if _hits_left <= 0:
		_enter(State.STALK, 0.0)
	wounded.emit()
	return Hit.WOUNDED


func _draw() -> void:
	super()
	var angle := facing.angle()
	if target != null and state == State.AIM:
		var locked := _state_left <= lock_time
		_draw_slice(angle - sweep_arc, angle + sweep_arc, Color(WARNING, 0.38 if locked else 0.16))
	elif target != null and state == State.SWEEP:
		_draw_slice(angle - sweep_arc * _sweep_side, angle + _claw_angle, Color(CLAW, 0.45))

	var open := state == State.OPEN
	var alpha := 0.35 if is_spawning() else 1.0
	var flash := _hurt_left > 0.0
	draw_set_transform(Vector2.ZERO, angle)
	# Abdomen, then the wing cases: shut over it, or spread to show the weak spot.
	_draw_oval(Vector2(-16, 0), Vector2(20, 10), Color(Color.WHITE if flash else BODY, alpha))
	if open:
		_draw_oval(Vector2(-17, 0), Vector2(13, 6), Color(WEAK_SPOT, alpha * (0.7 + 0.3 * sin(_state_left * 14.0))))
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(-4, 5 * side), angle + (0.95 * side if open else 0.0) * -1.0)
		_draw_oval(Vector2(-15, 1.5 * side), Vector2(18, 6), Color(SHELL, alpha))
	draw_set_transform(Vector2.ZERO, angle)
	_draw_oval(Vector2(6, 0), Vector2(12, 7), Color(BODY, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(16, -9), Vector2(27, 0), Vector2(16, 9)]),
			Color(BODY.lightened(0.2), alpha))
	draw_circle(Vector2(17, -7), 3.0, Color(WARNING, alpha))
	draw_circle(Vector2(17, 7), 3.0, Color(WARNING, alpha))
	for side: float in [-1.0, 1.0]:
		_draw_claw(side, alpha)
	draw_set_transform(Vector2.ZERO)


## Claws are folded, drawn back before a sweep, stretched during it, limp after.
func _draw_claw(side: float, alpha: float) -> void:
	var elbow := Vector2(20, 17 * side)
	var tip := Vector2(34, 7 * side)
	match state:
		State.AIM:
			elbow = Vector2(8, 24 * side)
			tip = Vector2(24, 33 * side)
		State.SWEEP:
			tip = Vector2.from_angle(_claw_angle + 0.12 * side) * reach
			elbow = tip * 0.45
		State.OPEN:
			elbow = Vector2(22, 20 * side)
			tip = Vector2(40, 24 * side)
	draw_polyline(PackedVector2Array([Vector2(8, 6 * side), elbow, tip]), Color(CLAW, alpha), 4.0, true)


func _draw_slice(from: float, to: float, color: Color) -> void:
	if absf(to - from) < 0.02:
		return
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 25:
		points.append(Vector2.from_angle(lerpf(from, to, i / 24.0)) * reach)
	draw_colored_polygon(points, color)


func _draw_oval(center: Vector2, size: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * size)
	draw_colored_polygon(points, color)
