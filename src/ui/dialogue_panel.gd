extends CanvasLayer

var _root: PanelContainer
var _title: Label
var _line: Label
var _action: Button
var _close: Button
var _open := false
var _quest_id := ""
var _mode := ""


func _ready() -> void:
	layer = 21
	_build()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_for_npc(npc_id: String) -> void:
	var quests := _quests()
	if quests == null:
		return
	var found: Dictionary = quests.quest_for_npc(npc_id)
	_open = true
	visible = true
	if found.is_empty():
		close()
		return
	var quest: Dictionary = found["quest"]
	_quest_id = str(quest.get("id", ""))
	_mode = str(found.get("mode", ""))
	_title.text = str(quest.get("title", ""))
	_line.text = quests.dialogue_line(quest, _mode)
	if _mode == "offer":
		_action.text = "Accept"
		_action.visible = true
	elif _mode == "complete":
		_action.text = "Turn in"
		_action.visible = true
	elif _mode == "locked":
		_line.text += "\nRequires level %s." % quest.get("min_level", 1)
		_action.visible = false
	else:
		_line.text += "\n%s" % quests.progress_label(quest)
		_action.visible = false


func close() -> void:
	_open = false
	visible = false


func is_open() -> bool:
	return _open


func _build() -> void:
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_root.offset_left = -280
	_root.offset_top = -280
	_root.offset_right = 280
	_root.offset_bottom = -150
	add_child(_root)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_root.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	_title = Label.new()
	column.add_child(_title)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_line)
	var row := HBoxContainer.new()
	column.add_child(row)
	_action = Button.new()
	_action.pressed.connect(_on_action)
	row.add_child(_action)
	_close = Button.new()
	_close.text = "Close"
	_close.pressed.connect(close)
	row.add_child(_close)


func _on_action() -> void:
	var quests := _quests()
	if quests == null or _quest_id.is_empty():
		return
	if _mode == "offer":
		quests.accept(_quest_id)
	elif _mode == "complete":
		quests.turn_in(_quest_id)
	close()


func _quests() -> Node:
	return get_parent().get_node_or_null("QuestLog")
