extends Node
## Plays the night garden ambience and sound effects by name. The mix lives here: every file is leveled to the
## same peak, and VOLUMES sets how loud each one is in the game.

const VOLUMES := {
	&"dart": -9.0,
	&"bounce": -9.0,
	&"recharge": -20.0,
	&"kill": -6.0,
	&"shield": -11.0,
	&"hurt": -4.0,
	&"death": -5.0,
	&"wasp": -12.0,
	&"mantis_hiss": -13.0,
	&"mantis_slash": -7.0,
	&"mantis_crunch": -4.0,
	&"wave_clear": -9.0,
	&"upgrade": -9.0,
}
const AMBIENCE_VOLUME := -20.0
## Semitones above the first kill. A pentatonic scale, so any chain sounds in tune.
const CHAIN_STEPS := [0, 2, 4, 7, 9, 12, 14, 16, 19]
const VOICES := 12
const MAX_LEVEL := 10
## The volume setting at which VOLUMES applies unchanged.
const DEFAULT_LEVEL := 8

## The player's volume setting, from 0 (off) to MAX_LEVEL.
var level := DEFAULT_LEVEL:
	set(value):
		level = value
		_update_ambience()

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _ambience := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: StringName in VOLUMES:
		_streams[id] = load("res://assets/sfx/%s.wav" % id)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	var garden: AudioStreamOggVorbis = load("res://assets/sfx/night_garden.ogg")
	garden.loop = true
	_ambience.stream = garden
	add_child(_ambience)
	_ambience.play()
	_update_ambience()


## `vary` shifts the pitch randomly by up to that fraction, so repeats don't grate.
func play(id: StringName, pitch := 1.0, vary := 0.0) -> void:
	if level == 0:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[id]
	voice.volume_db = VOLUMES[id] + level_db(level)
	voice.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	voice.play()


func ambience_playing() -> bool:
	return _ambience.playing and not _ambience.stream_paused


func _update_ambience() -> void:
	_ambience.stream_paused = level == 0
	if level > 0:
		_ambience.volume_db = AMBIENCE_VOLUME + level_db(level)


func stop() -> void:
	_ambience.stop()
	for voice in _voices:
		voice.stop()


func active_voices() -> int:
	return _voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing).size()


## Volume change for a setting. Squared, so the steps sound evenly spaced.
static func level_db(setting: int) -> float:
	return linear_to_db(pow(float(setting) / DEFAULT_LEVEL, 2.0))


## Pitch for the nth kill in a chain, counting from 1.
static func chain_pitch(count: int) -> float:
	var step: int = CHAIN_STEPS[clampi(count - 1, 0, CHAIN_STEPS.size() - 1)]
	return pow(2.0, step / 12.0)
