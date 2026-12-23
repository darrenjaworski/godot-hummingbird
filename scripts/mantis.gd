class_name Mantis
extends Enemy
## The boss. Armored all round while it stalks and sweeps its claws in a wide,
## shown arc. After sweeping it rests with its back open: only then, and only
## from behind, does a dart hurt it. Below half health it sweeps twice.
## The body is a sprite; the wing cases and claws are drawn in code.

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
				Sfx.play(&"mantis_slash", 1.0, 0.05)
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
	# A shorter wind-up plays the hiss faster, so it still peaks at the sweep.
	Sfx.play(&"mantis_hiss", aim_time / seconds)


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


## The body is a sprite behind this node, so the wing cases and claws draw over it.
func _update_look() -> void:
	super()
	var bright := 2.5 if _hurt_left > hurt_time * 0.5 else 1.0
	sprite.modulate = Color(bright, bright, bright, sprite.modulate.a)


func _draw() -> void:
	super()
	var angle := facing.angle()
	if target != null and state == State.AIM:
		var locked := _state_left <= lock_time
		_draw_slice(angle - sweep_arc, angle + sweep_arc, Color(WARNING, 0.38 if locked else 0.16))
	elif target != null and state == State.SWEEP:
		_draw_slice(angle - sweep_arc * _sweep_side, angle + _claw_angle, Color(CLAW, 0.45))

	var alpha := 0.35 if is_spawning() else 1.0
	if state == State.OPEN:
		draw_set_transform(Vector2.ZERO, angle)
		_draw_oval(Vector2(-20, 0), Vector2(24, 13), Color(WEAK_SPOT, 0.2 + 0.2 * sin(_state_left * 14.0)))
	for side: float in [-1.0, 1.0]:
		_draw_wing_case(side, angle, alpha)
	draw_set_transform(Vector2.ZERO, angle)
	for side: float in [-1.0, 1.0]:
		_draw_claw(side, alpha)
	draw_set_transform(Vector2.ZERO)


## Shut over the golden abdomen, or swung out to show it.
func _draw_wing_case(side: float, angle: float, alpha: float) -> void:
	var swing := -1.05 * side if state == State.OPEN else 0.0
	draw_set_transform(Vector2(4, 4 * side).rotated(angle), angle + swing)
	_draw_oval(Vector2(-24, 2.0 * side), Vector2(27, 9), Color(SHELL, alpha))
	_draw_oval(Vector2(-21, 2.5 * side), Vector2(19, 4), Color(BODY.darkened(0.15), alpha))


## Claws are folded, drawn back before a sweep, stretched during it, limp after.
func _draw_claw(side: float, alpha: float) -> void:
	var elbow := Vector2(27, 21 * side)
	var tip := Vector2(48, 9 * side)
	match state:
		State.AIM:
			elbow = Vector2(8, 30 * side)
			tip = Vector2(32, 44 * side)
		State.SWEEP:
			tip = Vector2.from_angle(_claw_angle + 0.12 * side) * reach
			elbow = tip * 0.42
		State.OPEN:
			elbow = Vector2(26, 26 * side)
			tip = Vector2(50, 34 * side)
	draw_line(Vector2(12, 7 * side), elbow, Color(BODY, alpha), 6.0, true)
	draw_circle(elbow, 4.0, Color(BODY, alpha))
	# A tapering blade with teeth along its inner edge.
	var along := elbow.direction_to(tip)
	var out := along.orthogonal() * (-side if state != State.SWEEP else -_sweep_side)
	var length := elbow.distance_to(tip)
	draw_colored_polygon(PackedVector2Array([elbow - out * 3.0, elbow + out * 3.0, tip]), Color(CLAW, alpha))
	for i in 3:
		var base := elbow + along * length * (0.2 + 0.2 * i)
		draw_colored_polygon(PackedVector2Array([
				base, base + along * 5.0, base + along * 4.0 - out * (6.0 - i)]), Color(CLAW, alpha))


## The slice starts outside the body, where touching it already hurts.
func _draw_slice(from: float, to: float, color: Color) -> void:
	if absf(to - from) < 0.02:
		return
	var points := PackedVector2Array()
	for i in 25:
		points.append(Vector2.from_angle(lerpf(from, to, i / 24.0)) * reach)
	for i in 25:
		points.append(Vector2.from_angle(lerpf(to, from, i / 24.0)) * radius)
	draw_colored_polygon(points, color)


func _draw_oval(center: Vector2, size: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * size)
	draw_colored_polygon(points, color)
