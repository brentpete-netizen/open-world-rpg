extends CanvasLayer

var _stats_label: Label
var _quest_label: Label
var _toast_label: Label
var _toast_left := 0.0
var _level_label: Label
var _level_left := 0.0
var _death_label: Label
var _time_label: Label
var _target_label: Label
var _auto_run_label: Label


func _ready() -> void:
	layer = 10
	_build()
	var stats := _stats()
	var quests := _quests()
	if stats != null:
		stats.stats_changed.connect(_refresh)
		stats.inventory_changed.connect(_refresh)
		stats.leveled_up.connect(_on_level_up)
		stats.toast.connect(_on_toast)
		stats.died.connect(_on_died)
		stats.respawned.connect(_on_respawned)
	if quests != null:
		quests.quests_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left = maxf(_toast_left - delta, 0.0)
		if _toast_left <= 0.0:
			_toast_label.visible = false
	if _level_left > 0.0:
		_level_left = maxf(_level_left - delta, 0.0)
		if _level_left <= 0.0:
			_level_label.visible = false
	_refresh_time()
	_refresh_target()
	_refresh_auto_run()


func _build() -> void:
	_stats_label = Label.new()
	_stats_label.position = Vector2(16, 80)
	_stats_label.add_theme_color_override("font_color", Color.WHITE)
	_stats_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_stats_label.add_theme_constant_override("shadow_offset_x", 1)
	_stats_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_stats_label)

	_quest_label = Label.new()
	_quest_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quest_label.offset_left = -360
	_quest_label.offset_top = 16
	_quest_label.offset_right = -16
	_quest_label.offset_bottom = 140
	_quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_label.add_theme_color_override("font_color", Color.WHITE)
	_quest_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_quest_label.add_theme_constant_override("shadow_offset_x", 1)
	_quest_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_quest_label)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_left = -280
	_toast_label.offset_top = 88
	_toast_label.offset_right = 280
	_toast_label.offset_bottom = 128
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.visible = false
	_toast_label.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	_toast_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(_toast_label)

	_level_label = Label.new()
	_level_label.set_anchors_preset(Control.PRESET_CENTER)
	_level_label.offset_left = -160
	_level_label.offset_top = -40
	_level_label.offset_right = 160
	_level_label.offset_bottom = 20
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.text = "LEVEL UP!"
	_level_label.visible = false
	_level_label.add_theme_font_size_override("font_size", 32)
	_level_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_level_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(_level_label)

	_death_label = Label.new()
	_death_label.set_anchors_preset(Control.PRESET_CENTER)
	_death_label.offset_left = -220
	_death_label.offset_top = -30
	_death_label.offset_right = 220
	_death_label.offset_bottom = 30
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.text = "You have fallen..."
	_death_label.visible = false
	_death_label.add_theme_font_size_override("font_size", 28)
	_death_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.85))
	_death_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(_death_label)

	_time_label = Label.new()
	_time_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_time_label.offset_left = -120
	_time_label.offset_top = 76
	_time_label.offset_right = 120
	_time_label.offset_bottom = 104
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.add_theme_color_override("font_color", Color.WHITE)
	_time_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_time_label.add_theme_constant_override("shadow_offset_x", 1)
	_time_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_time_label)
	_refresh_time()

	_target_label = Label.new()
	_target_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_target_label.offset_left = -180
	_target_label.offset_top = 104
	_target_label.offset_right = 180
	_target_label.offset_bottom = 132
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	_target_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_target_label.add_theme_constant_override("shadow_offset_x", 1)
	_target_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_target_label)
	_refresh_target()

	_auto_run_label = Label.new()
	_auto_run_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_auto_run_label.offset_left = -120
	_auto_run_label.offset_top = 132
	_auto_run_label.offset_right = 120
	_auto_run_label.offset_bottom = 156
	_auto_run_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_auto_run_label.add_theme_color_override("font_color", Color(0.75, 0.95, 1))
	_auto_run_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_auto_run_label.add_theme_constant_override("shadow_offset_x", 1)
	_auto_run_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_auto_run_label)
	_refresh_auto_run()


func _refresh() -> void:
	var stats := _stats()
	if stats != null:
		var next_xp: int = stats.xp_to_next()
		var xp_text := "%s XP" % stats.xp
		if next_xp > 0:
			xp_text = "%s/%s XP" % [stats.xp, next_xp]
		_stats_label.text = "Level %s\nHP %s/%s\nCopper %s\n%s" % [
			stats.level, int(stats.hp), int(stats.max_hp), stats.copper, xp_text
		]
		if stats.has_method("hp_regen_per_s"):
			_stats_label.text += "\nRegen %.2f HP/s" % stats.hp_regen_per_s()
	var quests := _quests()
	if quests == null:
		_quest_label.text = ""
		return
	var lines: PackedStringArray = []
	for quest in quests.active_quests():
		lines.append(str(quest.get("title", "")))
		lines.append(quests.progress_label(quest))
	_quest_label.text = "\n".join(lines)


func _on_level_up() -> void:
	var stats := _stats()
	_level_label.visible = true
	if stats != null:
		_level_left = stats.level_up_notice_s()
	_refresh()


func _on_died() -> void:
	_death_label.visible = true


func _on_respawned() -> void:
	_death_label.visible = false
	_refresh()


func _on_toast(text: String) -> void:
	if text == "LEVEL UP!":
		return
	var stats := _stats()
	_toast_label.text = text
	_toast_label.visible = true
	if stats != null:
		_toast_left = stats.loot_toast_s()


func _refresh_target() -> void:
	if _target_label == null:
		return
	var player := get_parent()
	if player == null:
		_target_label.text = ""
		return
	var target = player.get("current_target")
	if target == null or not is_instance_valid(target):
		_target_label.text = ""
		return
	_target_label.text = "Target: %s" % str(target.get("display_name"))


func _refresh_auto_run() -> void:
	if _auto_run_label == null:
		return
	var player := get_parent()
	if player != null and bool(player.get("auto_run_on")):
		_auto_run_label.text = "Auto-run"
	else:
		_auto_run_label.text = ""


func _refresh_time() -> void:
	if _time_label == null:
		return
	var cycle := get_tree().get_first_node_in_group("day_night_cycle")
	if cycle == null:
		_time_label.text = ""
		return
	_time_label.text = str(cycle.get("period_label"))


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")


func _quests() -> Node:
	return get_parent().get_node_or_null("QuestLog")
