extends Node

const SAVE_DIR := "user://saves"
const ACTIVE_PATH := "user://saves/active.txt"
const LEGACY_PATH := "user://savegame.json"
const Game := preload("res://src/scripts/core/game_state_lookup.gd")

signal saved
signal loaded

var active_name := ""


func _ready() -> void:
	_ensure_dir()
	_migrate_legacy()
	active_name = _session_save_name()
	_remember_active_name(active_name)
	var stats := _stats()
	var quests := _quests()
	if stats != null:
		stats.leveled_up.connect(save_game)
	if quests != null:
		quests.quest_turned_in.connect(save_game)


func save_game() -> void:
	if active_name.is_empty():
		return
	save_named(active_name)


func save_named(save_name: String) -> bool:
	var clean := _clean_name(save_name)
	if clean.is_empty():
		return false
	var payload := _payload(clean)
	if payload.is_empty():
		return false
	_ensure_dir()
	var file := FileAccess.open(_path_for(clean), FileAccess.WRITE)
	if file == null:
		push_error("Could not write save %s" % clean)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	active_name = clean
	_write_active(clean)
	_remember_active_name(clean)
	saved.emit()
	return true


func load_game() -> bool:
	if active_name.is_empty():
		return false
	return load_named(active_name)


func load_named(save_name: String) -> bool:
	var clean := _clean_name(save_name)
	var path := _path_for(clean)
	if clean.is_empty() or not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Save file must be a JSON object")
		return false
	var data: Dictionary = parsed
	var zone_path := str(data.get("zone_path", ""))
	var current_path := _current_zone_path()
	if not zone_path.is_empty() and zone_path != current_path:
		if not ResourceLoader.exists(zone_path):
			push_error("Saved zone is missing: %s" % zone_path)
			return false
		var state := Game.state()
		if state == null or not state.has_method("queue_save_load") or not state.has_method("travel_for_load"):
			return false
		state.queue_save_load(data, clean)
		active_name = clean
		_write_active(clean)
		state.travel_for_load(zone_path)
		loaded.emit()
		return true
	if not _apply(data):
		return false
	active_name = clean
	_write_active(clean)
	_remember_active_name(clean)
	Game.capture_from_player()
	loaded.emit()
	return true


func list_saves() -> Array[Dictionary]:
	var saves: Array[Dictionary] = []
	_ensure_dir()
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return saves
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_DIR.path_join(file_name)))
			if typeof(parsed) == TYPE_DICTIONARY:
				var data: Dictionary = parsed
				saves.append({
					"name": str(data.get("name", file_name.get_basename())),
					"level": int(data.get("level", 1)),
				})
		file_name = dir.get_next()
	dir.list_dir_end()
	saves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	return saves


func _payload(save_name: String) -> Dictionary:
	var stats := _stats()
	var quests := _quests()
	var player := get_parent() as Node3D
	if stats == null or quests == null or player == null:
		return {}
	Game.capture_from_player()
	var state := Game.state()
	var zone_id := ""
	var zone_path := _current_zone_path()
	if state != null:
		zone_id = str(state.current_zone_id)
		if zone_path.is_empty():
			zone_path = str(state.current_zone_path)
	return {
		"name": save_name,
		"level": stats.level,
		"xp": stats.xp,
		"copper": stats.copper,
		"hp": stats.hp,
		"max_hp": stats.max_hp,
		"position": [player.global_position.x, player.global_position.y, player.global_position.z],
		"inventory": stats.export_inventory(),
		"equipped_items": stats.export_equipped(),
		"quest_states": quests.export_state(),
		"current_zone_id": zone_id,
		"zone_path": zone_path,
	}


func _apply(data: Dictionary) -> bool:
	var stats := _stats()
	var quests := _quests()
	var player := get_parent() as Node3D
	if stats == null or quests == null or player == null:
		return false
	stats.apply_save(data)
	quests.apply_state(data.get("quest_states", {}))
	var position: Array = data.get("position", [])
	if position.size() >= 3:
		player.global_position = Vector3(float(position[0]), float(position[1]), float(position[2]))
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemy_spawner"):
		if node.has_method("reset_alive"):
			node.reset_alive()
	return true


func _migrate_legacy() -> void:
	if not FileAccess.file_exists(LEGACY_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEGACY_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	if not data.has("name"):
		data["name"] = "Previous"
	var path := _path_for(str(data["name"]))
	if FileAccess.file_exists(path):
		return
	_ensure_dir()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	if _read_active().is_empty():
		_write_active(str(data["name"]))


func _clean_name(save_name: String) -> String:
	var clean := save_name.strip_edges()
	clean = clean.replace("/", "").replace("\\", "").replace(":", "").replace("*", "").replace("?", "").replace("\"", "").replace("<", "").replace(">", "").replace("|", "")
	return clean


func _path_for(save_name: String) -> String:
	return SAVE_DIR.path_join("%s.json" % save_name)


func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func _read_active() -> String:
	if not FileAccess.file_exists(ACTIVE_PATH):
		return ""
	return FileAccess.get_file_as_string(ACTIVE_PATH).strip_edges()


func _write_active(save_name: String) -> void:
	_ensure_dir()
	var file := FileAccess.open(ACTIVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(save_name)


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")


func _quests() -> Node:
	return get_parent().get_node_or_null("QuestLog")


func _session_save_name() -> String:
	var state := Game.state()
	if state != null and not str(state.active_save_name).is_empty():
		return str(state.active_save_name)
	return _read_active()


func _remember_active_name(save_name: String) -> void:
	var state := Game.state()
	if state != null:
		state.active_save_name = save_name


func _current_zone_path() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	return scene.scene_file_path
