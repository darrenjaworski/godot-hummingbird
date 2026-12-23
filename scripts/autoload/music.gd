extends Node
## Background music in two locked layers: the garden loop always plays, and
## percussion fades in while the player chains kills.

const LAYERS := ["res://assets/music/garden.ogg", "res://assets/music/garden_percussion.ogg"]
const VOLUME := -9.0
const PAUSED_VOLUME := -17.0
const SILENT := -60.0
const FADE_IN := 0.6
const FADE_OUT := 4.0
## How long the percussion stays after the last chained kill.
const HOLD := 5.0

## The player's volume setting, from 0 (off) to Sfx.MAX_LEVEL.
var level := Sfx.DEFAULT_LEVEL:
	set(value):
		level = value
		if _player != null:
			_player.stream_paused = level == 0

## 0 is calm, 1 is full percussion.
var intensity := 0.0

var _hold_left := 0.0
var _player: AudioStreamPlayer
var _mix := AudioStreamSynchronized.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_mix.stream_count = LAYERS.size()
	for i in LAYERS.size():
		var layer: AudioStreamOggVorbis = load(LAYERS[i])
		layer.loop = true
		_mix.set_sync_stream(i, layer)
	_mix.set_sync_stream_volume(1, SILENT)
	_player = AudioStreamPlayer.new()
	_player.stream = _mix
	_player.volume_db = SILENT
	add_child(_player)
	_player.play()
	_player.stream_paused = level == 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


## Every way out goes through here. Audio still playing when the engine shuts
## down is reported as leaked, so stop it and give the mixer time to let go.
func quit_game() -> void:
	stop()
	Sfx.stop()
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_tree().quit()


func _process(delta: float) -> void:
	_hold_left = maxf(_hold_left - delta, 0.0)
	var target := 1.0 if _hold_left > 0.0 else 0.0
	intensity = move_toward(intensity, target, delta / (FADE_IN if target > intensity else FADE_OUT))
	_mix.set_sync_stream_volume(1, linear_to_db(maxf(intensity, 0.001)))
	if level == 0:
		return
	var volume := (PAUSED_VOLUME if get_tree().paused else VOLUME) + Sfx.level_db(level)
	_player.volume_db = lerpf(_player.volume_db, volume, 1.0 - exp(-6.0 * delta))


func excite() -> void:
	_hold_left = HOLD


func calm() -> void:
	_hold_left = 0.0


func is_playing() -> bool:
	return _player.playing and not _player.stream_paused


func stop() -> void:
	_player.stop()
