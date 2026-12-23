extends Node
## Best run and settings, kept in user://save.cfg between sessions.

const REAL_PATH := "user://save.cfg"

## Tests point this elsewhere so they never touch the player's save.
var path := REAL_PATH
var best_score := 0
var best_wave := 0
var tutorial_done := false
## Set by "How to play" to show the tutorial once more. Not saved.
var replay_tutorial := false


func _ready() -> void:
	load_file()


func load_file() -> void:
	var file := ConfigFile.new()
	# A missing or unreadable file just means defaults.
	file.load(path)
	best_score = file.get_value("best", "score", 0)
	best_wave = file.get_value("best", "wave", 0)
	tutorial_done = file.get_value("progress", "tutorial_done", false)
	Sfx.level = file.get_value("settings", "sound_level", Sfx.DEFAULT_LEVEL)
	Music.level = file.get_value("settings", "music_level", Sfx.DEFAULT_LEVEL)
	Feel.rumble_enabled = file.get_value("settings", "rumble", true)
	Feel.shake_enabled = file.get_value("settings", "shake", true)


func save_file() -> void:
	var file := ConfigFile.new()
	file.set_value("best", "score", best_score)
	file.set_value("best", "wave", best_wave)
	file.set_value("progress", "tutorial_done", tutorial_done)
	file.set_value("settings", "sound_level", Sfx.level)
	file.set_value("settings", "music_level", Music.level)
	file.set_value("settings", "rumble", Feel.rumble_enabled)
	file.set_value("settings", "shake", Feel.shake_enabled)
	var error := file.save(path)
	if error != OK:
		push_warning("Could not save to %s: %s" % [path, error_string(error)])


## Records a finished run. Returns true if it beat the best score.
func record_run(score: int, wave: int) -> bool:
	var is_best := score > best_score
	best_score = maxi(best_score, score)
	best_wave = maxi(best_wave, wave)
	save_file()
	return is_best
