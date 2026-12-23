class_name FeatherBurst
extends Node2D
## A puff of feathers that bursts out, then sways down and fades. Frees itself.

const COUNT := 14
const LIFETIME := 2.2
const COLORS := [Color("fdeccb"), Color("f0b840"), Color("cf6a0a")]

var colors: Array = COLORS

var _age := 0.0
## Each feather: position, velocity, angle, spin, size, color, sway phase.
var _feathers: Array[Dictionary] = []


func _ready() -> void:
	# Keep drifting behind the game over menu, which pauses the world.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in COUNT:
		var direction := Vector2.from_angle(TAU * i / COUNT + randf_range(-0.2, 0.2))
		_feathers.append({
			at = direction * 4.0,
			velocity = direction * randf_range(60.0, 170.0),
			angle = randf() * TAU,
			spin = randf_range(-5.0, 5.0),
			size = randf_range(0.7, 1.2),
			color = colors[i % colors.size()],
			phase = randf() * TAU,
		})


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	for feather in _feathers:
		feather.velocity *= exp(-3.5 * delta)
		var drift := Vector2(sin(_age * 4.0 + feather.phase) * 14.0, 12.0)
		feather.at += (feather.velocity + drift) * delta
		feather.angle += feather.spin * exp(-_age) * delta
	queue_redraw()


func _draw() -> void:
	var alpha := clampf((LIFETIME - _age) / (LIFETIME * 0.5), 0.0, 1.0)
	for feather in _feathers:
		draw_set_transform(feather.at, feather.angle, Vector2.ONE * feather.size)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-6.0, 0.0), Vector2(-2.0, -2.2), Vector2(3.0, -1.8),
			Vector2(6.0, 0.0), Vector2(3.0, 1.8), Vector2(-2.0, 2.2),
		]), Color(feather.color, alpha))
	draw_set_transform(Vector2.ZERO)
