extends Node

const PLAYER_DATA_PATH := "res://data/player.json"

var level := 1
var xp := 0
var copper := 0
var hp := 0.0
var max_hp := 0.0
var inventory: Dictionary = {}
var equipped_items: Dictionary = {}
var quest_states: Dictionary = {}
var current_zone_id := ""
var current_zone_path := ""
var active_save_name := ""
var has_session := false
var pending_spawn_id := ""
var pending_save: Dictionary = {}

var _traveling := false
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _fade_alpha := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_fade()


func is_traveling() -> bool:
	return _traveling


func capture_from_player() -> void:
	var player := _player()
	if player == null:
		return
	var stats := player.get_node_or_null("PlayerStats")
	var quests := player.get_node_or_null("QuestLog")
	var save := player.get_node_or_null("SaveGame")
	if stats == null:
		return
	level = int(stats.level)
	xp = int(stats.xp)
	copper = int(stats.copper)
	hp = float(stats.hp)
	max_hp = float(stats.max_hp)
	inventory = stats.export_inventory()
	equipped_items = stats.export_equipped()
	if quests != null and quests.has_method("export_state"):
		quest_states = quests.export_state()
	if save != null:
		active_save_name = str(save.active_name)
	var scene := get_tree().current_scene
	if scene != null:
		current_zone_path = scene.scene_file_path
	has_session = true


func apply_to_player() -> void:
	if not has_session and pending_save.is_empty():
		return
	var player := _player()
	if player == null:
		return
	var stats := player.get_node_or_null("PlayerStats")
	var quests := player.get_node_or_null("QuestLog")
	if stats == null or not stats.has_method("apply_save"):
		return
	var payload := pending_save if not pending_save.is_empty() else _snapshot()
	stats.apply_save(payload)
	if quests != null and quests.has_method("apply_state"):
		quests.apply_state(payload.get("quest_states", {}))
	has_session = true
	capture_from_player()


func notify_zone_ready(zone_id: String, zone_path: String) -> void:
	call_deferred("_finish_zone_arrival", zone_id, zone_path)


func travel_to(zone_path: String, spawn_id: String) -> void:
	if _traveling or zone_path.is_empty():
		return
	if not ResourceLoader.exists(zone_path):
		push_error("Missing zone scene %s" % zone_path)
		return
	_traveling = true
	capture_from_player()
	pending_spawn_id = spawn_id
	pending_save = {}
	await _fade_to(1.0)
	var err := get_tree().change_scene_to_file(zone_path)
	if err != OK:
		push_error("Could not load zone %s" % zone_path)
		pending_spawn_id = ""
		await _fade_to(0.0)
		_traveling = false


func queue_save_load(data: Dictionary, save_name: String) -> void:
	pending_save = data.duplicate(true)
	pending_spawn_id = ""
	active_save_name = save_name
	has_session = true
	_apply_pending_fields(data)


func travel_for_load(zone_path: String) -> void:
	if zone_path.is_empty() or not ResourceLoader.exists(zone_path):
		push_error("Missing saved zone %s" % zone_path)
		return
	_traveling = true
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(zone_path)
	if err != OK:
		push_error("Could not load saved zone %s" % zone_path)
		_traveling = false


func _finish_zone_arrival(zone_id: String, zone_path: String) -> void:
	current_zone_id = zone_id
	if not zone_path.is_empty():
		current_zone_path = zone_path
	var loaded_save := not pending_save.is_empty()
	if loaded_save or has_session:
		apply_to_player()
	if not pending_spawn_id.is_empty():
		_place_at_spawn(pending_spawn_id)
		pending_spawn_id = ""
	elif loaded_save:
		_place_at_saved_position(pending_save)
	pending_save = {}
	capture_from_player()
	if _traveling:
		await _fade_to(0.0)
		_auto_save()
		_traveling = false
	elif _fade_alpha > 0.0:
		await _fade_to(0.0)


func _snapshot() -> Dictionary:
	return {
		"level": level,
		"xp": xp,
		"copper": copper,
		"hp": hp,
		"max_hp": max_hp,
		"inventory": inventory.duplicate(),
		"equipped_items": equipped_items.duplicate(),
		"quest_states": quest_states.duplicate(true),
	}


func _apply_pending_fields(data: Dictionary) -> void:
	level = int(data.get("level", level))
	xp = int(data.get("xp", xp))
	copper = int(data.get("copper", copper))
	hp = float(data.get("hp", hp))
	max_hp = float(data.get("max_hp", max_hp))
	var bag: Variant = data.get("inventory", {})
	if typeof(bag) == TYPE_DICTIONARY:
		inventory = (bag as Dictionary).duplicate()
	var equipped: Variant = data.get("equipped_items", {})
	if typeof(equipped) == TYPE_DICTIONARY:
		equipped_items = (equipped as Dictionary).duplicate()
	var quests: Variant = data.get("quest_states", {})
	if typeof(quests) == TYPE_DICTIONARY:
		quest_states = (quests as Dictionary).duplicate(true)
	current_zone_id = str(data.get("current_zone_id", current_zone_id))
	current_zone_path = str(data.get("zone_path", current_zone_path))


func _place_at_spawn(spawn_id: String) -> void:
	var player := _player()
	if player == null:
		return
	var spawn := _find_spawn(spawn_id)
	if spawn == null:
		push_error("Missing SpawnPoint %s" % spawn_id)
		return
	_move_player(player, spawn.global_position, spawn.global_rotation.y)


func _place_at_saved_position(data: Dictionary) -> void:
	var player := _player()
	if player == null:
		return
	var position: Array = data.get("position", [])
	if position.size() < 3:
		return
	var at := Vector3(float(position[0]), float(position[1]), float(position[2]))
	_move_player(player, at, player.rotation.y)


func _move_player(player: Node3D, at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.rotation.y = yaw
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO


func _find_spawn(spawn_id: String) -> Node3D:
	for node in get_tree().get_nodes_in_group("spawn_point"):
		if node is Node3D and str(node.get("spawn_id")) == spawn_id:
			return node as Node3D
	return null


func _auto_save() -> void:
	var player := _player()
	if player == null:
		return
	var save := player.get_node_or_null("SaveGame")
	if save != null and save.has_method("save_game"):
		save.save_game()


func _player() -> Node3D:
	var nodes := get_tree().get_nodes_in_group("player")
	if nodes.is_empty():
		var scene := get_tree().current_scene
		if scene != null:
			return scene.get_node_or_null("Player") as Node3D
		return null
	return nodes[0] as Node3D


func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 80
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func _fade_to(target: float) -> void:
	if _fade_rect == null:
		_build_fade()
	var duration := _fade_s()
	if duration <= 0.0:
		_set_fade(target)
		return
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_set_fade, _fade_alpha, target, duration)
	await tween.finished


func _set_fade(alpha: float) -> void:
	_fade_alpha = alpha
	if _fade_rect != null:
		_fade_rect.color = Color(0, 0, 0, alpha)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP if alpha > 0.0 else Control.MOUSE_FILTER_IGNORE


func _fade_s() -> float:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAYER_DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Player data must be an object")
		return 0.0
	var data: Dictionary = parsed
	if not data.has("fade_s"):
		push_error("Player data is missing fade_s")
		return 0.0
	return float(data["fade_s"])
