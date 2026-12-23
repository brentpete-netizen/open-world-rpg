extends CanvasLayer

var _root: PanelContainer
var _body: VBoxContainer
var _open := false


func _ready() -> void:
	layer = 20
	_build()
	var stats := _stats()
	if stats != null:
		stats.inventory_changed.connect(_refresh)
		stats.stats_changed.connect(_refresh)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func open() -> void:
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
	_root.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_root.offset_left = 24
	_root.offset_top = -280
	_root.offset_right = 360
	_root.offset_bottom = 280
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
	if _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	var stats := _stats()
	if stats == null:
		return
	_body.add_child(_label("Inventory"))
	_body.add_child(_label("Copper: %s" % stats.copper))
	_body.add_child(_label("Main hand: %s" % _equipped_name(stats, "main_hand")))
	_body.add_child(_label("Back: %s" % _equipped_name(stats, "back")))
	_body.add_child(_label("Head: %s" % _equipped_name(stats, "head")))
	_body.add_child(_label("Chest: %s" % _equipped_name(stats, "chest")))
	_body.add_child(_label("Arms: %s" % _equipped_name(stats, "arms")))
	_body.add_child(_label("Hands: %s" % _equipped_name(stats, "hands")))
	_body.add_child(_label("Legs: %s" % _equipped_name(stats, "legs")))
	_body.add_child(_label("Feet: %s" % _equipped_name(stats, "feet")))
	_body.add_child(_label("Bag"))
	for item_id in stats.bag_ids():
		var item: Dictionary = stats.item_def(item_id)
		var count: int = stats.item_count(item_id)
		var caption := "%s x%s" % [item.get("name", item_id), count]
		if str(item.get("type", "")) == "consumable":
			var use_button := Button.new()
			use_button.text = "Use %s" % caption
			use_button.pressed.connect(_use.bind(item_id))
			_body.add_child(use_button)
		elif str(item.get("slot", "")).is_empty():
			_body.add_child(_label(caption))
		else:
			var button := Button.new()
			button.text = "Equip %s" % caption
			button.pressed.connect(_equip.bind(item_id))
			_body.add_child(button)


func _equip(item_id: String) -> void:
	var stats := _stats()
	if stats != null:
		stats.equip_from_bag(item_id)


func _use(item_id: String) -> void:
	var stats := _stats()
	if stats != null and stats.has_method("use_consumable"):
		stats.use_consumable(item_id)


func _equipped_name(stats: Node, slot: String) -> String:
	var item_id: String = stats.equipped_id(slot)
	if item_id.is_empty():
		return "Empty"
	var item: Dictionary = stats.item_def(item_id)
	return str(item.get("name", item_id))


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")
