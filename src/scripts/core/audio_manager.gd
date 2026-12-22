extends Node

const AUDIO_DATA_PATH := "res://data/audio.json"
const SFX_BUS := "SFX"
const AMBIENCE_BUS := "Ambience"

var _data: Dictionary = {}
var _streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _volumes: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_data = _load_audio_data()
	_scan_audio_root(str(_data.get("audio_root", "res://src/assets/audio")))
	_warn_missing_catalog()
	_build_sfx_pool()
	_load_settings()
	_apply_all_volumes()


func play_sfx(id: String, pitch_variance: float = 0.08) -> void:
	var paths := _sfx_paths(id)
	if paths.is_empty():
		push_warning("AudioManager: no SFX mapped for '%s'" % id)
		return
	var path := str(paths[randi() % paths.size()])
	var stream := _stream_for(path)
	if stream == null:
		return
	var player := _next_sfx_player()
	player.stream = stream
	player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	player.play()


func get_stream(path: String) -> AudioStream:
	return _stream_for(path)


func make_looping_stream(path: String) -> AudioStream:
	var stream := _stream_for(path)
	if stream == null:
		return null
	var copy := stream.duplicate()
	if copy is AudioStreamOggVorbis:
		(copy as AudioStreamOggVorbis).loop = true
	elif copy is AudioStreamWAV:
		(copy as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	return copy


func attach_loop_3d(parent: Node3D, entry: Dictionary, local_position: Vector3 = Vector3.ZERO) -> AudioStreamPlayer3D:
	if parent == null or entry.is_empty():
		return null
	var stream := make_looping_stream(str(entry.get("path", "")))
	if stream == null:
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = AMBIENCE_BUS
	player.max_distance = float(entry.get("max_distance_m", 0.0))
	player.unit_size = float(entry.get("unit_size_m", 1.0))
	player.volume_db = float(entry.get("volume_db", 0.0))
	player.position = local_position
	parent.add_child(player)
	player.play()
	return player


func audio_data() -> Dictionary:
	return _data


func get_volume(bus_name: String) -> float:
	return float(_volumes.get(bus_name, 1.0))


func set_volume(bus_name: String, linear: float) -> void:
	_volumes[bus_name] = clampf(linear, 0.0, 1.0)
	_apply_bus_volume(bus_name)
	_save_settings()


func _load_audio_data() -> Dictionary:
	var file := FileAccess.open(AUDIO_DATA_PATH, FileAccess.READ)
	if file == null:
		push_warning("AudioManager: missing audio data at %s" % AUDIO_DATA_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("AudioManager: audio data must be a JSON object")
		return {}
	return parsed


func _scan_audio_root(root_path: String) -> void:
	_scan_dir(root_path)


func _scan_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("AudioManager: could not scan %s" % path)
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var child := path.path_join(name)
		if dir.current_is_dir():
			_scan_dir(child)
		elif name.ends_with(".ogg") or name.ends_with(".wav"):
			_load_stream_file(child)
		name = dir.get_next()
	dir.list_dir_end()


func _load_stream_file(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: missing audio file %s" % path)
		return
	var loaded: Resource = load(path)
	if loaded is AudioStream:
		_streams[path] = loaded
	else:
		push_warning("AudioManager: %s is not an audio stream" % path)


func _warn_missing_catalog() -> void:
	var sfx: Dictionary = _data.get("sfx", {})
	for id in sfx.keys():
		for path in _sfx_paths(str(id)):
			if not _streams.has(str(path)):
				push_warning("AudioManager: catalog file missing for %s: %s" % [id, path])
	var ambience: Dictionary = _data.get("ambience", {})
	for key in ["day", "night"]:
		var entry: Dictionary = ambience.get(key, {})
		var path := str(entry.get("path", ""))
		if not path.is_empty() and not _streams.has(path):
			push_warning("AudioManager: ambience file missing: %s" % path)
	var positional: Dictionary = _data.get("positional", {})
	for id in positional.keys():
		var entry: Dictionary = positional[id]
		var path := str(entry.get("path", ""))
		if not path.is_empty() and not _streams.has(path):
			push_warning("AudioManager: positional file missing for %s: %s" % [id, path])


func _sfx_paths(id: String) -> Array:
	var sfx: Dictionary = _data.get("sfx", {})
	var mapped: Variant = sfx.get(id, [])
	if typeof(mapped) == TYPE_STRING:
		return [mapped]
	if typeof(mapped) == TYPE_ARRAY:
		return mapped
	return []


func _stream_for(path: String) -> AudioStream:
	if path.is_empty():
		push_warning("AudioManager: empty audio path")
		return null
	if _streams.has(path):
		return _streams[path]
	if ResourceLoader.exists(path):
		_load_stream_file(path)
		if _streams.has(path):
			return _streams[path]
	push_warning("AudioManager: missing audio file %s" % path)
	return null


func _build_sfx_pool() -> void:
	var pool_size := int(_data.get("sfx_pool_size", 8))
	for _i in pool_size:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_sfx_players.append(player)


func _next_sfx_player() -> AudioStreamPlayer:
	var player := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	return player


func _load_settings() -> void:
	var defaults: Dictionary = _data.get("default_volumes", {})
	_volumes = {
		"Master": float(defaults.get("Master", 1.0)),
		"SFX": float(defaults.get("SFX", 1.0)),
		"Ambience": float(defaults.get("Ambience", 1.0)),
	}
	var settings_path := str(_data.get("settings_path", "user://settings.json"))
	if not FileAccess.file_exists(settings_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(settings_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("AudioManager: settings file must be a JSON object")
		return
	var saved: Dictionary = parsed.get("volumes", parsed)
	for bus_name in _volumes.keys():
		if saved.has(bus_name):
			_volumes[bus_name] = clampf(float(saved[bus_name]), 0.0, 1.0)


func _save_settings() -> void:
	var settings_path := str(_data.get("settings_path", "user://settings.json"))
	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if file == null:
		push_warning("AudioManager: could not write %s" % settings_path)
		return
	file.store_string(JSON.stringify({"volumes": _volumes}, "\t"))


func _apply_all_volumes() -> void:
	for bus_name in _volumes.keys():
		_apply_bus_volume(str(bus_name))


func _apply_bus_volume(bus_name: String) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_warning("AudioManager: missing audio bus %s" % bus_name)
		return
	var linear := float(_volumes.get(bus_name, 1.0))
	AudioServer.set_bus_mute(index, linear <= 0.0)
	if linear > 0.0:
		AudioServer.set_bus_volume_db(index, linear_to_db(linear))
