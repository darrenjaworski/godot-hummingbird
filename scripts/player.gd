class_name Player
extends CharacterBody2D
## Left stick moves, right stick aims, one button darts. The dart is both the
## dodge and the only attack: it is invulnerable, pierces, and kills refund it.

signal stats_changed
signal died
## Emitted when the death animation is over.
signal death_finished

const RADIUS := 8.0
const MAX_BOUNCES := 4
const MAX_RICOCHETS := 3

@export_group("Move")
@export var speed := 150.0
@export var acceleration := 1400.0

@export_group("Dart")
@export var dart_speed := 900.0
@export var dart_time := 0.14
@export var dart_buffer := 0.1
@export var max_charges := 2
@export var recharge_time := 0.9

## Kills closer together than this count as one chain.
@export var chain_time := 1.5

@export_group("Upgrades")
@export var ricochet_time := 0.04
@export var slipstream_time := 1.2
@export var slipstream_boost := 0.3
@export var needle_time := 0.035
@export var needle_recharge_penalty := 0.15
@export var afterimage_time := 0.4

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
@export var death_time := 1.4

var aim := Vector2.RIGHT
var health := 0
var charges := 0
var upgrades := {}
var chain := 0

var _dart_direction := Vector2.ZERO
var _dart_left := 0.0
var _dart_bounces := 0
var _already_hit: Array[Enemy] = []
var _aim_hold_left := 0.0
var _slipstream_left := 0.0
var _chain_left := 0.0
var _overreaching := false
## Afterimage segments: [from, to, seconds left].
var _trail: Array[Array] = []
var _buffer_left := 0.0
var _recharge_left := 0.0
var _invulnerable_left := 0.0

@onready var bird: Bird = $Bird


func _ready() -> void:
	health = max_health
	charges = max_charges


func _physics_process(delta: float) -> void:
	if health <= 0:
		return
	_update_aim(delta)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	_slipstream_left = maxf(_slipstream_left - delta, 0.0)
	_chain_left = maxf(_chain_left - delta, 0.0)
	if _chain_left <= 0.0:
		chain = 0
	_recharge(delta)
	_update_trail(delta)

	_buffer_left = maxf(_buffer_left - delta, 0.0)
	if Controls.dart_pressed():
		_buffer_left = dart_buffer
	if _buffer_left > 0.0 and _can_pay_for_dart() and not is_darting():
		_start_dart()

	if is_darting():
		_move_dart(delta)
		_dart_left = maxf(_dart_left - delta, 0.0)
		if not is_darting():
			velocity = _dart_direction * speed
	else:
		velocity = velocity.move_toward(Controls.get_move() * _move_speed(), acceleration * delta)
		move_and_slide()
	_update_bird()
	queue_redraw()


func is_darting() -> bool:
	return _dart_left > 0.0


## How full the next dart is, from 0 to 1.
func recharge_progress() -> float:
	return clampf(1.0 - _recharge_left / _recharge_duration(), 0.0, 1.0)


func add_upgrade(id: StringName) -> void:
	if id == Upgrades.NECTAR:
		health = mini(health + 1, max_health)
		return
	upgrades[id] = stacks(id) + 1


func stacks(id: StringName) -> int:
	return upgrades.get(id, 0)


func take_hit() -> void:
	if is_darting() or _invulnerable_left > 0.0 or health <= 0:
		return
	health -= 1
	if health <= 0:
		_die()
		return
	_invulnerable_left = hurt_invulnerability
	Sfx.play(&"hurt")
	Feel.rumble(0.6, 1.0, 0.25)
	Feel.shake(8.0)
	Feel.hit_stop(0.09)
	stats_changed.emit()


func _die() -> void:
	velocity = Vector2.ZERO
	_dart_left = 0.0
	_trail.clear()
	queue_redraw()
	var burst := FeatherBurst.new()
	burst.position = position
	add_sibling(burst)
	Sfx.play(&"death")
	Music.calm()
	Feel.rumble(0.8, 1.0, 0.5)
	Feel.shake(10.0)
	Feel.hit_stop(0.18)
	stats_changed.emit()
	died.emit()
	bird.die(death_time).finished.connect(death_finished.emit)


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


## Overreach can spend health, but never the last flower.
func _can_pay_for_dart() -> bool:
	return charges > 0 or (stacks(Upgrades.OVERREACH) > 0 and health > 1)


func _recharge_duration() -> float:
	return recharge_time * (1.0 + needle_recharge_penalty * stacks(Upgrades.LONG_NEEDLE))


func _update_trail(delta: float) -> void:
	for segment in _trail:
		segment[2] -= delta
	_trail = _trail.filter(func(segment: Array) -> bool: return segment[2] > 0.0)
	for segment in _trail:
		for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
			if not _touches(enemy, segment[0], segment[1]):
				continue
			match enemy.take_dart(segment[0]):
				Enemy.Hit.KILLED:
					_on_kill()
				Enemy.Hit.WOUNDED:
					_on_wound()


func _touches(enemy: Enemy, from: Vector2, to: Vector2) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
	return closest.distance_to(enemy.global_position) <= RADIUS + enemy.radius


func _start_dart() -> void:
	var targets: Array[Vector2] = []
	# Assist is for sticks; a mouse is already precise.
	if Controls.using_joypad:
		for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
			targets.append(enemy.global_position)
	_dart_direction = assisted_aim(
			global_position, aim, targets, assist_range, deg_to_rad(assist_degrees))
	_dart_left = dart_time + needle_time * stacks(Upgrades.LONG_NEEDLE)
	_dart_bounces = 0
	_already_hit.clear()
	_buffer_left = 0.0
	_overreaching = charges == 0
	if _overreaching:
		health -= 1
	else:
		charges -= 1
	Sfx.play(&"dart", 1.0, 0.08)
	Feel.rumble(0.3, 0.0, 0.08)
	stats_changed.emit()


## Moves one tick of the dart, reflecting off walls. Each leg is checked for
## hits separately so a bounce can't skip past an enemy.
func _move_dart(delta: float) -> void:
	var motion := _dart_direction * dart_speed * delta
	for leg in MAX_BOUNCES + 1:
		var from := global_position
		var collision := move_and_collide(motion)
		var deflected := _hit_enemies_between(from, global_position)
		if stacks(Upgrades.AFTERIMAGE) > 0:
			_trail.append([from, global_position, afterimage_time * stacks(Upgrades.AFTERIMAGE)])
		if deflected or collision == null:
			return
		motion = collision.get_remainder().bounce(collision.get_normal())
		Sfx.play(&"bounce", 1.0, 0.08)
		_bounce(collision.get_normal())


func _bounce(normal: Vector2) -> void:
	_dart_direction = _dart_direction.bounce(normal)
	_dart_bounces += 1
	if _dart_bounces <= MAX_RICOCHETS:
		_dart_left += ricochet_time * stacks(Upgrades.RICOCHET)
	Feel.rumble(0.3, 0.2, 0.06)
	Feel.shake(2.0)


func _move_speed() -> float:
	if _slipstream_left <= 0.0:
		return speed
	return speed * (1.0 + slipstream_boost * stacks(Upgrades.SLIPSTREAM))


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


## Returns true if a shield deflected the dart.
func _hit_enemies_between(from: Vector2, to: Vector2) -> bool:
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy in _already_hit or not _touches(enemy, from, to):
			continue
		match enemy.take_dart(from):
			Enemy.Hit.KILLED:
				_on_kill()
			Enemy.Hit.WOUNDED:
				_already_hit.append(enemy)
				_on_wound()
			Enemy.Hit.BLOCKED:
				_already_hit.append(enemy)
				Sfx.play(&"shield", 1.0, 0.03)
				global_position = Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
				var normal := enemy.block_normal(from)
				if _dart_direction.dot(normal) < 0.0:
					_bounce(normal)
				return true
	return false


## Hurting the boss refunds the dart, like a kill, but doesn't add to the chain.
func _on_wound() -> void:
	charges = maxi(charges, mini(charges + 1, max_charges))
	Sfx.play(&"mantis_crunch", 1.0, 0.05)
	Music.excite()
	Feel.rumble(0.6, 0.9, 0.16)
	Feel.shake(6.0)
	Feel.hit_stop(0.08)
	stats_changed.emit()


func _on_kill() -> void:
	var refund := 1
	var limit := max_charges
	if _dart_bounces > 0:
		refund += stacks(Upgrades.BANK_SHOT)
		limit += stacks(Upgrades.BANK_SHOT)
	# maxi keeps darts already banked past the normal limit.
	charges = maxi(charges, mini(charges + refund, limit))
	if _overreaching:
		_overreaching = false
		health = mini(health + 1, max_health)
	if stacks(Upgrades.SLIPSTREAM) > 0:
		_slipstream_left = slipstream_time
	chain += 1
	_chain_left = chain_time
	Sfx.play(&"kill", Sfx.chain_pitch(chain))
	if chain >= 2:
		Music.excite()
	Feel.rumble(0.4, 0.7, 0.12)
	Feel.shake(4.0)
	Feel.hit_stop(0.05)
	stats_changed.emit()


func _recharge(delta: float) -> void:
	if charges >= max_charges:
		_recharge_left = _recharge_duration()
		return
	_recharge_left -= delta
	if _recharge_left <= 0.0:
		charges += 1
		Sfx.play(&"recharge")
		_recharge_left = _recharge_duration()
		stats_changed.emit()


func _update_bird() -> void:
	bird.darting = is_darting()
	bird.rotation = (_dart_direction if is_darting() else aim).angle()
	bird.modulate.a = 0.4 if _invulnerable_left > 0.0 and not is_darting() else 1.0


func _draw() -> void:
	if health <= 0:
		return
	for segment in _trail:
		draw_line(segment[0] - global_position, segment[1] - global_position,
				Color("ffd166", 0.5 * minf(segment[2] / afterimage_time, 1.0)), RADIUS * 1.4)
	if is_darting():
		draw_line(Vector2.ZERO, -_dart_direction * 44.0, Color("ffd166", 0.45), RADIUS)
	else:
		draw_line(aim * 29.0, aim * 45.0, Color("f2e9dc", 0.35), 1.5)
