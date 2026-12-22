extends Node

signal quests_changed
signal quest_turned_in

const QUESTS_PATH := "res://data/quests.json"
const Audio := preload("res://src/scripts/core/audio_lookup.gd")

var _quests: Array[Dictionary] = []
var _accepted: Dictionary = {}
var _completed: Dictionary = {}
var _kills: Dictionary = {}


func _ready() -> void:
	_quests = _load_quests()
	var stats := _stats()
	if stats != null:
		stats.inventory_changed.connect(_on_progress_changed)
		stats.stats_changed.connect(_on_progress_changed)
	quests_changed.emit()


func note_kill(enemy_id: String) -> void:
	for quest in _quests:
		var quest_id := str(quest.get("id", ""))
		if not _accepted.has(quest_id) or _completed.has(quest_id):
			continue
		var objective: Dictionary = quest.get("objective", {})
		if str(objective.get("type", "")) != "kill":
			continue
		if str(objective.get("target_enemy_id", "")) != enemy_id:
			continue
		_kills[quest_id] = int(_kills.get(quest_id, 0)) + 1
	quests_changed.emit()


func quest_for_npc(npc_id: String) -> Dictionary:
	var turn_in := {}
	var offer := {}
	var progress := {}
	for quest in _quests:
		if str(quest.get("giver_npc", "")) != npc_id:
			continue
		var quest_id := str(quest.get("id", ""))
		if _completed.has(quest_id):
			continue
		if _accepted.has(quest_id):
			if objective_complete(quest):
				turn_in = quest
			elif progress.is_empty():
				progress = quest
			continue
		if offer.is_empty() and can_offer(quest):
			offer = quest
		elif progress.is_empty() and _is_next_locked(quest):
			progress = quest
	if not turn_in.is_empty():
		return {"quest": turn_in, "mode": "complete"}
	if not offer.is_empty():
		return {"quest": offer, "mode": "offer"}
	if not progress.is_empty():
		var mode := "in_progress"
		if not _accepted.has(str(progress.get("id", ""))):
			mode = "locked"
		return {"quest": progress, "mode": mode}
	return {}


func can_offer(quest: Dictionary) -> bool:
	var quest_id := str(quest.get("id", ""))
	if _accepted.has(quest_id) or _completed.has(quest_id):
		return false
	var stats := _stats()
	if stats == null:
		return false
	if stats.level < int(quest.get("min_level", 1)):
		return false
	var prerequisite := str(quest.get("prerequisite_quest_id", ""))
	if not prerequisite.is_empty() and not _completed.has(prerequisite):
		return false
	return true


func accept(quest_id: String) -> void:
	for quest in _quests:
		if str(quest.get("id", "")) != quest_id:
			continue
		if can_offer(quest):
			_accepted[quest_id] = true
			Audio.play_sfx("quest_accept")
			quests_changed.emit()
		return


func turn_in(quest_id: String) -> void:
	for quest in _quests:
		if str(quest.get("id", "")) != quest_id:
			continue
		if not _accepted.has(quest_id) or _completed.has(quest_id):
			return
		if not objective_complete(quest):
			return
		var stats := _stats()
		if stats == null:
			return
		var objective: Dictionary = quest.get("objective", {})
		if str(objective.get("type", "")) == "collect_from_kill":
			var item_id := str(objective.get("item_id", ""))
			var need := int(objective.get("required_count", 0))
			if not stats.remove_item(item_id, need):
				return
		var rewards: Dictionary = quest.get("rewards", {})
		stats.add_xp(int(rewards.get("xp", 0)))
		stats.add_copper(int(rewards.get("copper", 0)))
		for item_id in rewards.get("item_ids", []):
			stats.add_item(str(item_id), 1)
		_completed[quest_id] = true
		Audio.play_sfx("quest_complete")
		quests_changed.emit()
		quest_turned_in.emit()
		return


func export_state() -> Dictionary:
	return {
		"accepted": _accepted.keys(),
		"completed": _completed.keys(),
		"kills": _kills.duplicate(),
	}


func apply_state(data: Dictionary) -> void:
	_accepted.clear()
	_completed.clear()
	_kills.clear()
	for quest_id in data.get("accepted", []):
		_accepted[str(quest_id)] = true
	for quest_id in data.get("completed", []):
		_completed[str(quest_id)] = true
	var kills: Dictionary = data.get("kills", {})
	for quest_id in kills.keys():
		_kills[str(quest_id)] = int(kills[quest_id])
	quests_changed.emit()


func objective_complete(quest: Dictionary) -> bool:
	return progress_count(quest) >= required_count(quest)


func progress_count(quest: Dictionary) -> int:
	var objective: Dictionary = quest.get("objective", {})
	var kind := str(objective.get("type", ""))
	if kind == "collect_from_kill":
		var stats := _stats()
		if stats == null:
			return 0
		return stats.item_count(str(objective.get("item_id", "")))
	if kind == "kill":
		return int(_kills.get(str(quest.get("id", "")), 0))
	return 0


func required_count(quest: Dictionary) -> int:
	var objective: Dictionary = quest.get("objective", {})
	return int(objective.get("required_count", 0))


func progress_label(quest: Dictionary) -> String:
	var objective: Dictionary = quest.get("objective", {})
	var kind := str(objective.get("type", ""))
	var current := mini(progress_count(quest), required_count(quest))
	var need := required_count(quest)
	if kind == "collect_from_kill":
		var stats := _stats()
		var item_name := str(objective.get("item_id", "Item"))
		if stats != null:
			var item: Dictionary = stats.item_def(str(objective.get("item_id", "")))
			if not item.is_empty():
				item_name = str(item.get("name", item_name))
		return "%s: %s/%s" % [item_name, current, need]
	if kind == "kill":
		return "Kills: %s/%s" % [current, need]
	return "%s/%s" % [current, need]


func active_quests() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	for quest in _quests:
		var quest_id := str(quest.get("id", ""))
		if _accepted.has(quest_id) and not _completed.has(quest_id):
			active.append(quest)
	return active


func dialogue_line(quest: Dictionary, mode: String) -> String:
	var dialogue: Dictionary = quest.get("dialogue", {})
	if mode == "complete":
		return str(dialogue.get("complete", ""))
	if mode == "offer" or mode == "locked":
		return str(dialogue.get("offer", ""))
	return str(dialogue.get("in_progress", ""))


func _is_next_locked(quest: Dictionary) -> bool:
	var quest_id := str(quest.get("id", ""))
	if _accepted.has(quest_id) or _completed.has(quest_id):
		return false
	var prerequisite := str(quest.get("prerequisite_quest_id", ""))
	if not prerequisite.is_empty() and not _completed.has(prerequisite):
		return false
	var stats := _stats()
	if stats == null:
		return false
	return stats.level < int(quest.get("min_level", 1))


func _on_progress_changed() -> void:
	quests_changed.emit()


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")


func _load_quests() -> Array[Dictionary]:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUESTS_PATH))
	var quests: Array[Dictionary] = []
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Quests data must be an array")
		return quests
	for entry in parsed:
		if typeof(entry) == TYPE_DICTIONARY:
			quests.append(entry)
	return quests
