extends Control
## The boss's remaining health, with a hint until the first hit lands.

const FULL := Color("ef476f")
const EMPTY := Color(1, 1, 1, 0.16)
const PIP := Vector2(20, 6)
const GAP := 4.0

var boss: Mantis:
	set(value):
		boss = value
		visible = boss != null
		if boss != null:
			boss.wounded.connect(queue_redraw)
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(boss):
		return
	var width := boss.max_health * (PIP.x + GAP) - GAP
	for i in boss.max_health:
		var at := Vector2((size.x - width) / 2.0 + i * (PIP.x + GAP), size.y - PIP.y)
		draw_rect(Rect2(at, PIP), FULL if i < boss.health else EMPTY)
	if boss.health == boss.max_health:
		draw_string(get_theme_default_font(), Vector2(0, size.y - 13), "Dodge its claws, then dart into its open back",
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("fdeccb"))
