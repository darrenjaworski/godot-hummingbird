extends SceneTree
## Renders assets/icon.png from the game's own bird and garden. Needs a display:
##   godot --path . -s tools/make_icon.gd

const SIZE := 1024
## macOS icons leave a margin around a rounded square.
const PLATE := 824.0


func _init() -> void:
	_render.call_deferred()


func _render() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var plate := Panel.new()
	plate.position = Vector2.ONE * (SIZE - PLATE) / 2.0
	plate.size = Vector2(PLATE, PLATE)
	plate.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var style := StyleBoxFlat.new()
	style.bg_color = Color("17303d")
	style.set_corner_radius_all(185)
	style.corner_detail = 24
	plate.add_theme_stylebox_override("panel", style)
	view.add_child(plate)

	var garden := Sprite2D.new()
	garden.texture = load("res://assets/sprites/arena.png")
	garden.centered = false
	garden.scale = Vector2.ONE * PLATE / garden.texture.get_height()
	garden.modulate = Color(1.25, 1.25, 1.25)
	plate.add_child(garden)

	var bird: Node2D = load("res://scenes/bird.tscn").instantiate()
	bird.position = Vector2(PLATE * 0.46, PLATE * 0.54)
	bird.rotation = -0.78
	bird.scale = Vector2.ONE * 17.0
	plate.add_child(bird)

	await create_timer(0.3).timeout
	var image := view.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://assets/icon.png"))
	quit()
