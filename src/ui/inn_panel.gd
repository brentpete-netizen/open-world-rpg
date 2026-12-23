extends CanvasLayer

var _root: PanelContainer
var _body: VBoxContainer
var _open := false
var _inn: Dictionary = {}


func _ready() -> void:
	layer = 21
	_build()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open(inn: Dictionary) -> void:
	_inn = inn
	_open = true
	visible = true
	_refresh()


func close() -> void:
	_open = false
	visible = false


func is_open() -> bool:
	return _open


func _build() -> void:
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_root.offset_left = -360
	_root.offset_top = -220
	_root.offset_right = -24
	_root.offset_bottom = 220
	add_child(_root)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_root.add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	margin.add_child(_body)


func _refresh() -> void:
	if not _open or _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	var stats := _stats()
	if stats == null:
		return
	_body.add_child(_label(str(_inn.get("name", "Inn"))))
	_body.add_child(_label("Copper: %s" % stats.copper))
	var cost := int(_inn.get("rest_copper", 0))
	var rest := Button.new()
	rest.text = "Rest to full HP (%s copper)" % cost
	rest.pressed.connect(_rest.bind(false))
	_body.add_child(rest)
	var morning := Button.new()
	morning.text = "Rest until Morning (%s copper)" % cost
	morning.pressed.connect(_rest.bind(true))
	_body.add_child(morning)
	var npc_id := str(_inn.get("npc_id", ""))
	var quests := get_parent().get_node_or_null("QuestLog")
	if quests != null and not npc_id.is_empty() and not quests.quest_for_npc(npc_id).is_empty():
		var talk := Button.new()
		talk.text = "Talk"
		talk.pressed.connect(_talk)
		_body.add_child(talk)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.pressed.connect(close)
	_body.add_child(close_button)


func _rest(until_morning: bool) -> void:
	var stats := _stats()
	if stats == null:
		return
	var cost := int(_inn.get("rest_copper", 0))
	if not stats.spend_copper(cost):
		return
	if bool(_inn.get("heal_to_full", true)):
		stats.restore_full_hp()
	if until_morning:
		var cycle := get_tree().get_first_node_in_group("day_night_cycle")
		if cycle != null and cycle.has_method("set_time_hours"):
			cycle.set_time_hours(float(_inn.get("morning_hours", 0.0)))
	_refresh()


func _talk() -> void:
	var npc_id := str(_inn.get("npc_id", ""))
	close()
	var dialogue := get_parent().get_node_or_null("DialoguePanel")
	if dialogue != null:
		dialogue.open_for_npc(npc_id)


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")
