class_name SettingsToggles
extends VBoxContainer
## Sound, rumble and shake switches, shared by the title screen and pause menu.

var sound: CheckButton
var rumble: CheckButton
var shake: CheckButton


func _ready() -> void:
	sound = _add("Sound", Sfx.enabled, func(on: bool) -> void: Sfx.enabled = on)
	rumble = _add("Rumble", Feel.rumble_enabled, func(on: bool) -> void: Feel.rumble_enabled = on)
	shake = _add("Screen shake", Feel.shake_enabled, func(on: bool) -> void: Feel.shake_enabled = on)


func _add(label: String, on: bool, apply: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = label
	button.button_pressed = on
	button.toggled.connect(func(value: bool) -> void:
		apply.call(value)
		Save.save_file())
	add_child(button)
	return button
