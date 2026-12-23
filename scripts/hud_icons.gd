extends Control
## Health as flowers and darts as feathers. The next feather fills as it
## recharges, and darts banked past the limit appear as extra feathers.

const PETAL := Color("c3aef0")
const POLLEN := Color("ffd166")
const FEATHER := Color("f0b840")
const SPINE := Color("fdeccb")
const EMPTY := Color("33485a")
const SPACING := 20.0
const GAP := 14.0

var player: Player


func _process(_delta: float) -> void:
	queue_redraw()


## Where the health flowers are on screen, for the tutorial to point at.
func health_rect() -> Rect2:
	return Rect2(global_position, Vector2(SPACING * player.max_health, size.y))


func darts_rect() -> Rect2:
	var start := SPACING * player.max_health + GAP
	return Rect2(global_position + Vector2(start, 0.0), Vector2(SPACING * 0.8 * player.max_charges + 2.0, size.y))


func _draw() -> void:
	if player == null:
		return
	var at := Vector2(9.0, size.y / 2.0)
	for i in player.max_health:
		_draw_flower(at, i < player.health)
		at.x += SPACING
	at.x += GAP
	for i in maxi(player.charges, player.max_charges):
		var fill := 1.0 if i < player.charges else 0.0
		if i == player.charges:
			fill = player.recharge_progress()
		_draw_feather(at, fill)
		at.x += SPACING * 0.8


func _draw_flower(at: Vector2, alive: bool) -> void:
	for i in 5:
		var petal := at + Vector2.UP.rotated(TAU * i / 5.0) * 4.6
		draw_circle(petal, 3.7, PETAL if alive else EMPTY)
	draw_circle(at, 2.8, POLLEN if alive else EMPTY.darkened(0.35))


func _draw_feather(at: Vector2, fill: float) -> void:
	draw_set_transform(at, 0.35)
	draw_colored_polygon(_feather_shape(1.0), EMPTY)
	if fill > 0.05:
		# Dimmer until it is ready, so a nearly full feather can't pass for a full one.
		draw_colored_polygon(_feather_shape(fill), FEATHER if fill >= 1.0 else FEATHER.darkened(0.4))
	draw_line(Vector2(0.0, 10.0), Vector2(0.0, -5.0), SPINE if fill >= 1.0 else EMPTY.lightened(0.2), 1.2)
	draw_set_transform(Vector2.ZERO)


## Feather outline, filled from the quill up to `fill` of its height.
func _feather_shape(fill: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 9:
		var t := fill * i / 8.0
		var width := 4.6 * pow(sin(PI * clampf(t * 0.92 + 0.06, 0.0, 1.0)), 0.7)
		var y := 7.0 - 16.0 * t
		left.append(Vector2(-width, y))
		right.append(Vector2(width, y))
	right.reverse()
	left.append_array(right)
	return left
