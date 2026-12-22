class_name Bird
extends Node2D
## The player's look: body sprite plus fluttering wings. Visual only; the
## hitbox stays on Player.

const WING := preload("res://assets/sprites/hummingbird_wing.png")
const WING_LENGTH := 19.0
const FLAPS_PER_SECOND := 11.0

var darting := false

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Darting tucks the wings back; otherwise they beat, with a faint blur behind.
	var beat := 0.5 + 0.5 * sin(_time * TAU * FLAPS_PER_SECOND)
	for side: float in [-1.0, 1.0]:
		if darting:
			_draw_wing(side, 1.3, 1.0)
		else:
			_draw_wing(side, 0.6, 0.25)
			_draw_wing(side, lerpf(0.9, 0.3, beat), 0.95)


## `back` is how far the wing sweeps towards the tail, in radians.
func _draw_wing(side: float, back: float, alpha: float) -> void:
	# The art points up with its leading edge on the left, so x is mirrored
	# to put that edge towards the beak.
	var size := WING.get_size()
	var unit := WING_LENGTH / size.y
	draw_set_transform(Vector2(4.0, 1.5 * side), back * side, Vector2(-unit, -side * unit))
	draw_texture(WING, Vector2(-size.x / 2.0, -size.y), Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO)
