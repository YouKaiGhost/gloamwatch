class_name GloamAudio
extends Node

const EFFECT_PATHS := {
	"shot": "res://assets/audio/shot.wav",
	"collect": "res://assets/audio/collect.wav",
	"pulse": "res://assets/audio/pulse.wav",
	"hurt": "res://assets/audio/hurt.wav",
	"level": "res://assets/audio/level.wav",
	"boss": "res://assets/audio/boss.wav"
}

var _music_player: AudioStreamPlayer
var _effect_players: Array[AudioStreamPlayer] = []
var _effect_streams: Dictionary = {}
var _music_enabled: bool = true
var _audio_enabled: bool = true
var _last_shot_time: float = -10.0


func _ready() -> void:
	for effect_name in EFFECT_PATHS:
		_effect_streams[effect_name] = load(EFFECT_PATHS[effect_name])
	_music_player = AudioStreamPlayer.new()
	var music_stream := load("res://assets/audio/sea_breath.wav") as AudioStreamWAV
	if music_stream != null:
		music_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music_stream.loop_begin = 0
		music_stream.loop_end = music_stream.mix_rate * 18
	_music_player.stream = music_stream
	_music_player.volume_db = -20.0
	add_child(_music_player)
	for i in range(5):
		var player := AudioStreamPlayer.new()
		player.volume_db = -4.0
		add_child(player)
		_effect_players.append(player)


func start_music() -> void:
	if _audio_enabled and _music_enabled and _music_player != null and not _music_player.playing:
		_music_player.play()


func toggle_music() -> bool:
	_music_enabled = not _music_enabled
	if _music_player != null:
		if _music_enabled:
			start_music()
		else:
			_music_player.stop()
	return _music_enabled


func set_enabled(enabled: bool) -> void:
	_audio_enabled = enabled
	if not enabled:
		shutdown()
	else:
		start_music()


func shutdown() -> void:
	_audio_enabled = false
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	for player in _effect_players:
		player.stop()
		player.stream = null
	_effect_streams.clear()


func play_effect(effect_name: String) -> void:
	if not _audio_enabled or not _effect_streams.has(effect_name):
		return
	var now := float(Time.get_ticks_msec()) / 1000.0
	if effect_name == "shot":
		if now - _last_shot_time < 0.07:
			return
		_last_shot_time = now
	var available: AudioStreamPlayer
	for candidate in _effect_players:
		if not candidate.playing:
			available = candidate
			break
	if available == null:
		available = _effect_players[0]
	available.stream = _effect_streams[effect_name]
	available.pitch_scale = 1.0 + fposmod(now * 1.73, 0.12) - 0.06
	available.volume_db = -5.0 if effect_name != "boss" else -1.5
	available.play()
