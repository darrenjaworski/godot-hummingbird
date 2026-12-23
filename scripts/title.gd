extends Control
## Title screen: play, tutorial, settings, best run and quit.

@onready var bird: Bird = $Bird
@onready var best: Label = $Menu/Best
@onready var play_button: Button = $Menu/Play
@onready var how_button: Button = $Menu/Bottom/HowToPlay
@onready var quit_button: Button = $Menu/Bottom/Quit

@onready var _bird_home := bird.position

var _time := 0.0


func _ready() -> void:
	best.text = "Best: wave %d, score %d" % [Save.best_wave, Save.best_score]
	best.visible = Save.best_wave > 0
	play_button.pressed.connect(_play)
	how_button.pressed.connect(_show_tutorial)
	quit_button.pressed.connect(Music.quit_game)
	play_button.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	bird.position = _bird_home + Vector2(sin(_time * 0.9) * 7.0, sin(_time * 1.7) * 5.0)


func _show_tutorial() -> void:
	Save.replay_tutorial = true
	_play()


func _play() -> void:
	Sfx.play(&"upgrade")
	get_tree().change_scene_to_file("res://scenes/main.tscn")
