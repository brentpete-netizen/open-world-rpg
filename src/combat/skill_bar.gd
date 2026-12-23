extends CanvasLayer

signal attacked

const SKILLS_PATH := "res://data/skills.json"
const Audio := preload("res://src/scripts/core/audio_lookup.gd")
const EXPECTED_IDS: Array[String] = [
	"spear_jab",
	"thrown_spear",
	"natures_repose",
	"health_potion",
	"natures_strike",
	"snare_trap",
]

var _skills: Array[Dictionary] = []
var _cooldown_left: Array[float] = []
var _auto_attack_on := false
var _in_tree_shade := false
var _repose: Dictionary = {}
var _repose_left := 0.0
var _repose_tick := 0.0
var _slot_labels: Array[Label] = []
var _detail: Label


func _ready() -> void:
	_skills = _load_skills()
	_cooldown_left.resize(_skills.size())
	_cooldown_left.fill(0.0)
	_build_bar()
	var stats := _stats()
	if stats != null:
		stats.inventory_changed.connect(_refresh)
	var quests := get_parent().get_node_or_null("QuestLog")
	if quests != null and quests.has_signal("quests_changed"):
		quests.quests_changed.connect(_refresh)


func set_in_tree_shade(active: bool) -> void:
	_in_tree_shade = active


func _load_skills() -> Array[Dictionary]:
	var file := FileAccess.open(SKILLS_PATH, FileAccess.READ)
	if file == null:
		push_error("Missing skills at %s" % SKILLS_PATH)
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Skills data must be an array")
		return []
	var skills: Array[Dictionary] = []
	var loaded_ids: Array[String] = []
	for entry in parsed:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		skills.append(entry)
		loaded_ids.append(str(entry.get("id", "")))
	for expected_id in EXPECTED_IDS:
		if expected_id not in loaded_ids:
			push_error("Skill bar is missing %s" % expected_id)
	skills.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("slot", 0)) < int(b.get("slot", 0))
	)
	return skills


func _build_bar() -> void:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	root.offset_top = -132.0
	root.offset_bottom = -16.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(column)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	for _skill in _skills:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(148, 72)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
		row.add_child(panel)
		_slot_labels.append(label)
	_detail = Label.new()
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_detail)
	_refresh()


func _process(delta: float) -> void:
	var changed := false
	for i in _cooldown_left.size():
		if _cooldown_left[i] > 0.0:
			_cooldown_left[i] = maxf(_cooldown_left[i] - delta, 0.0)
			changed = true
	if _repose_left > 0.0:
		_repose_left = maxf(_repose_left - delta, 0.0)
		if _in_tree_shade and not _repose.is_empty():
			_repose_tick -= delta
			if _repose_tick <= 0.0:
				_repose_tick = float(_repose["tick_interval_s"])
				var repose_stats := _stats()
				if repose_stats != null:
					repose_stats.heal(float(_repose["heal_per_tick"]))
				_detail.text = "%s restores %s HP." % [_repose["name"], _repose["heal_per_tick"]]
		if _repose_left <= 0.0:
			_repose = {}
	var stats := _stats()
	if _auto_attack_on and (stats == null or not stats.has_method("is_dead") or not stats.is_dead()):
		if not _encounter_active():
			_stop_auto_attack()
		else:
			_try_auto_attack()
	if changed:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var stats := _stats()
	if stats != null and stats.has_method("is_dead") and stats.is_dead():
		return
	for i in _skills.size():
		var action := "skill_%d" % int(_skills[i]["slot"])
		if event.is_action_pressed(action):
			_activate(i)
			get_viewport().set_input_as_handled()
			return


func _activate(index: int) -> void:
	if _cooldown_left[index] > 0.0:
		return
	var skill := _skills[index]
	var stats := _stats()
	var min_level := int(skill.get("min_level", 1))
	if stats != null and int(stats.level) < min_level:
		_detail.text = "%s unlocks at level %s." % [skill["name"], min_level]
		_refresh()
		return
	if _quest_locked(skill):
		_detail.text = "%s unlocks after A Ranger's Edge." % skill["name"]
		_refresh()
		return
	var skill_type := str(skill.get("type", ""))
	match skill_type:
		"melee_auto_attack":
			if _auto_attack_on:
				_stop_auto_attack()
			elif not _encounter_active():
				_detail.text = "%s needs a living target." % skill["name"]
			else:
				_auto_attack_on = true
				_detail.text = "%s on." % skill["name"]
				_try_auto_attack()
		"ranged_pull":
			if not _hit_target(skill):
				_detail.text = "%s needs a target in range." % skill["name"]
			else:
				attacked.emit()
				Audio.play_sfx("thrown_spear")
				_cooldown_left[index] = float(skill["cooldown_s"])
				_detail.text = "%s hits for %s. Stamina is still unset, so nothing is spent." % [
					skill["name"], _attack_damage(skill)
				]
		"buff_conditional_heal":
			_cooldown_left[index] = float(skill["cooldown_s"])
			_repose = skill
			_repose_left = float(skill["duration_s"])
			_repose_tick = 0.0
			Audio.play_sfx("natures_repose")
			var condition := str(skill.get("condition", ""))
			if condition == "in_tree_shade" and not _in_tree_shade:
				_detail.text = "%s needs tree shade, so the heal does not tick." % skill["name"]
			else:
				_detail.text = "%s is active." % skill["name"]
		"strike_heal":
			if not _hit_target(skill):
				_detail.text = "%s needs a target in range." % skill["name"]
			else:
				var healed := _attack_damage(skill)
				if stats != null and stats.has_method("heal"):
					stats.heal(healed)
				attacked.emit()
				Audio.play_sfx("natures_strike")
				_cooldown_left[index] = float(skill["cooldown_s"])
				_detail.text = "%s hits for %s and restores %s HP." % [skill["name"], healed, healed]
		"snare_root":
			if not _hit_target(skill):
				_detail.text = "%s needs a target in range." % skill["name"]
			else:
				var target := _target()
				if target != null and target.has_method("apply_root"):
					target.apply_root(float(skill.get("root_s", 0.0)))
				attacked.emit()
				_cooldown_left[index] = float(skill["cooldown_s"])
				_detail.text = "%s hits for %s and roots the target." % [skill["name"], skill.get("damage", 0)]
		"consumable_heal":
			if stats == null or stats.item_count("health_potion") <= 0:
				_detail.text = "No Health Potion left."
			elif stats.use_health_potion():
				Audio.play_sfx("health_potion")
				_cooldown_left[index] = float(skill["cooldown_s"])
				_detail.text = "%s restores %s HP." % [skill["name"], skill["heal_amount"]]
			else:
				_detail.text = "No Health Potion left."
		_:
			_cooldown_left[index] = float(skill.get("cooldown_s", 0.0))
			_detail.text = "%s is ready." % skill["name"]
	_refresh()


func _refresh() -> void:
	for i in _skills.size():
		var skill := _skills[i]
		var line := "%s  %s" % [skill["slot"], skill["name"]]
		var stats := _stats()
		if stats != null and int(stats.level) < int(skill.get("min_level", 1)):
			line += "\nLocked"
		elif _quest_locked(skill):
			line += "\nLocked"
		elif str(skill.get("type", "")) == "melee_auto_attack":
			line += "\n" + ("ON" if _auto_attack_on else "OFF")
		elif str(skill.get("type", "")) == "consumable_heal":
			var count := 0
			if stats != null:
				count = stats.item_count("health_potion")
			if _cooldown_left[i] > 0.0:
				line += "\n%.1f s  x%s" % [_cooldown_left[i], count]
			else:
				line += "\nx%s" % count
		elif _cooldown_left[i] > 0.0:
			line += "\n%.1f s" % _cooldown_left[i]
		else:
			line += "\nReady"
		_slot_labels[i].text = line


func _try_auto_attack() -> void:
	if _skills.is_empty():
		return
	var index := 0
	for i in _skills.size():
		if str(_skills[i].get("type", "")) == "melee_auto_attack":
			index = i
			break
	if _cooldown_left[index] > 0.0:
		return
	var skill := _skills[index]
	if _hit_target(skill):
		attacked.emit()
		Audio.play_sfx("spear_jab")
		_cooldown_left[index] = float(skill["cooldown_s"])
		_detail.text = "%s hits for %s." % [skill["name"], _attack_damage(skill)]
		_refresh()


func _hit_target(skill: Dictionary) -> bool:
	var target := _target()
	if target == null:
		return false
	var player := get_parent() as Node3D
	if player == null:
		return false
	if player.global_position.distance_to(target.global_position) > float(skill.get("range_m", 0)):
		return false
	if not target.has_method("take_damage"):
		return false
	var dealt := float(skill.get("damage", 0))
	if str(skill.get("type", "")) != "snare_root":
		dealt = _attack_damage(skill)
	target.take_damage(dealt, str(skill.get("id", "")))
	return true


func _attack_damage(skill: Dictionary) -> float:
	var stats := _stats()
	var base := float(skill.get("damage", 0))
	if stats == null:
		return base
	return stats.attack_damage(base)


func _encounter_active() -> bool:
	var target := _target()
	if target == null:
		return false
	if target.get("hp") != null and float(target.get("hp")) <= 0.0:
		return false
	return true


func _stop_auto_attack() -> void:
	if not _auto_attack_on:
		return
	_auto_attack_on = false
	var skill_name := ""
	for skill in _skills:
		if str(skill.get("type", "")) == "melee_auto_attack":
			skill_name = str(skill.get("name", ""))
			break
	if not skill_name.is_empty():
		_detail.text = "%s off." % skill_name
	_refresh()


func _target() -> Node3D:
	var player := get_parent()
	if player == null:
		return null
	var target = player.get("current_target")
	if target == null or not is_instance_valid(target):
		return null
	return target as Node3D


func _quest_locked(skill: Dictionary) -> bool:
	var quest_id := str(skill.get("unlock_quest", ""))
	if quest_id.is_empty():
		return false
	var quests := get_parent().get_node_or_null("QuestLog")
	if quests == null or not quests.has_method("is_complete"):
		return true
	return not bool(quests.is_complete(quest_id))


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")
