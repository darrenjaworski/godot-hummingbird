extends Node
## Plays sound effects by name. The mix lives here: every file is leveled to the
## same peak, and VOLUMES sets how loud each one is in the game.

const VOLUMES := {
	&"dart": -9.0,
	&"bounce": -9.0,
	&"recharge": -20.0,
	&"kill": -6.0,
	&"shield": -11.0,
	&"hurt": -4.0,
	&"wasp": -12.0,
	&"wave_clear": -9.0,
	&"upgrade": -9.0,
}
## Semitones above the first kill. A pentatonic scale, so any chain sounds in tune.
const CHAIN_STEPS := [0, 2, 4, 7, 9, 12, 14, 16, 19]
const VOICES := 12

var enabled := true

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: StringName in VOLUMES:
		_streams[id] = load("res://assets/sfx/%s.wav" % id)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


## `vary` shifts the pitch randomly by up to that fraction, so repeats don't grate.
func play(id: StringName, pitch := 1.0, vary := 0.0) -> void:
	if not enabled:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[id]
	voice.volume_db = VOLUMES[id]
	voice.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	voice.play()


func active_voices() -> int:
	return _voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing).size()


## Pitch for the nth kill in a chain, counting from 1.
static func chain_pitch(count: int) -> float:
	var step: int = CHAIN_STEPS[clampi(count - 1, 0, CHAIN_STEPS.size() - 1)]
	return pow(2.0, step / 12.0)
