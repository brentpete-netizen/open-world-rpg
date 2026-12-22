extends Node

const SAVE_PATH := "user://savegame.json"

signal saved
signal loaded


func _ready() -> void:
	var stats := _stats()
	var quests := _quests()
	if stats != null:
		stats.leveled_up.connect(save_game)
	if quests != null:
		quests.quest_turned_in.connect(save_game)


func save_game() -> void:
	var stats := _stats()
	var quests := _quests()
	var player := get_parent() as Node3D
	if stats == null or quests == null or player == null:
		return
	var payload := {
		"level": stats.level,
		"xp": stats.xp,
		"copper": stats.copper,
		"hp": stats.hp,
		"position": [player.global_position.x, player.global_position.y, player.global_position.z],
		"inventory": stats.export_inventory(),
		"equipped_items": stats.export_equipped(),
		"quest_states": quests.export_state(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(payload, "\t"))
	saved.emit()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Save file must be a JSON object")
		return false
	var data: Dictionary = parsed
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
	loaded.emit()
	return true


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")


func _quests() -> Node:
	return get_parent().get_node_or_null("QuestLog")
