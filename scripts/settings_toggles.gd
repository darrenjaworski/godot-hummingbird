class_name SettingsToggles
extends VBoxContainer
## Volume sliders plus rumble and shake switches, shared by the title screen
## and pause menu. Changes save immediately.

const FOCUS_COLOR := Color("ffd166")

var sound: HSlider
var music: HSlider
var rumble: CheckButton
var shake: CheckButton


func _ready() -> void:
	sound = _add_slider("Sound", Sfx.level, func(level: int) -> void:
		Sfx.level = level
		Sfx.play(&"kill"))
	music = _add_slider("Music", Music.level, func(level: int) -> void: Music.level = level)
	rumble = _add_switch("Rumble", Feel.rumble_enabled, func(on: bool) -> void: Feel.rumble_enabled = on)
	shake = _add_switch("Screen shake", Feel.shake_enabled, func(on: bool) -> void: Feel.shake_enabled = on)


func _add_slider(text: String, level: int, apply: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 31.0
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = "  " + text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = Sfx.MAX_LEVEL
	slider.value = level
	slider.custom_minimum_size.x = 92.0
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.custom_minimum_size.x = 30.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.text = _level_text(level)
	slider.value_changed.connect(func(value: float) -> void:
		apply.call(int(value))
		number.text = _level_text(int(value))
		Save.save_file())
	# Sliders barely show focus by default, which matters with a controller.
	slider.focus_entered.connect(func() -> void: row.modulate = FOCUS_COLOR)
	slider.focus_exited.connect(func() -> void: row.modulate = Color.WHITE)
	for child: Control in [label, slider, number]:
		row.add_child(child)
	add_child(row)
	return slider


func _level_text(level: int) -> String:
	return "Off" if level == 0 else str(level)


func _add_switch(text: String, on: bool, apply: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = text
	button.button_pressed = on
	button.toggled.connect(func(value: bool) -> void:
		apply.call(value)
		Save.save_file())
	add_child(button)
	return button
