extends Node

const Audio := preload("res://src/scripts/core/audio_lookup.gd")

var _day: AudioStreamPlayer
var _night: AudioStreamPlayer
var _day_weight := 1.0
var _crossfade_s := 4.0
var _started := false


func _ready() -> void:
	var data: Dictionary = Audio.audio_data()
	var ambience: Dictionary = data.get("ambience", {})
	_crossfade_s = float(ambience.get("crossfade_s", 4.0))
	_day = _make_player("DayAmbience", ambience.get("day", {}))
	_night = _make_player("NightAmbience", ambience.get("night", {}))
	_apply_weights(true)


func _process(delta: float) -> void:
	if _day == null or _night == null:
		return
	var target := 1.0 if _is_day_period() else 0.0
	if _crossfade_s <= 0.0:
		_day_weight = target
	else:
		_day_weight = move_toward(_day_weight, target, delta / _crossfade_s)
	_apply_weights(false)


func _make_player(node_name: String, entry: Variant) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = "Ambience"
	add_child(player)
	if typeof(entry) != TYPE_DICTIONARY:
		return player
	var stream := Audio.make_looping_stream(str(entry.get("path", "")))
	if stream == null:
		return player
	player.stream = stream
	return player


func _is_day_period() -> bool:
	var cycle := get_tree().get_first_node_in_group("day_night_cycle")
	if cycle == null:
		return true
	var label := str(cycle.get("period_label"))
	var data: Dictionary = Audio.audio_data()
	var ambience: Dictionary = data.get("ambience", {})
	var day: Dictionary = ambience.get("day", {})
	var periods: Array = day.get("periods", [])
	return label in periods


func _apply_weights(force_play: bool) -> void:
	if _day == null or _night == null:
		return
	_set_player_weight(_day, _day_weight, force_play)
	_set_player_weight(_night, 1.0 - _day_weight, force_play)
	_started = true


func _set_player_weight(player: AudioStreamPlayer, weight: float, force_play: bool) -> void:
	if player.stream == null:
		return
	if weight <= 0.001:
		player.volume_db = -80.0
		if player.playing and not force_play:
			return
		if player.playing:
			player.stop()
		return
	player.volume_db = linear_to_db(weight)
	if force_play or not player.playing:
		player.play()
