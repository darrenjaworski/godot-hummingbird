class_name Bird
extends Node2D
## The player's look: body sprite plus fluttering wings. Visual only; the
## hitbox stays on Player. The wings are placeholders until there is wing art.

const WING := Color("fbeed6")
const FLAPS_PER_SECOND := 11.0

var darting := false

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Darting tucks the wings back; otherwise they beat, with a faint blur behind.
	var beat := 0.5 + 0.5 * sin(_time * TAU * FLAPS_PER_SECOND)
	var sweep := -13.0 if darting else lerpf(-5.0, 2.0, beat)
	var span := 7.0 if darting else lerpf(13.0, 17.0, beat)
	for side: float in [-1.0, 1.0]:
		if not darting:
			_draw_wing(side, -1.5, 16.0, 0.25)
		_draw_wing(side, sweep, span, 0.85)


func _draw_wing(side: float, sweep: float, span: float, alpha: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(5.0, 2.0 * side),
		Vector2(4.0 + sweep * 0.5, span * 0.65 * side),
		Vector2(sweep, span * side),
		Vector2(-3.0 + sweep * 0.5, span * 0.55 * side),
		Vector2(-2.0, 2.0 * side),
	]), Color(WING, alpha))
