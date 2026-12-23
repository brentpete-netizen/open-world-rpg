extends CanvasLayer

const Audio := preload("res://src/scripts/core/audio_lookup.gd")
const VENDORS_PATH := "res://data/vendors.json"

var _root: PanelContainer
var _body: VBoxContainer
var _open := false
var _vendor_id := "wagon_vendor"
var _vendor_name := "Wagon Vendor"
var _buys_loot := true


func _ready() -> void:
	layer = 21
	_build()
	var stats := _stats()
	if stats != null:
		stats.inventory_changed.connect(_refresh)
		stats.stats_changed.connect(_refresh)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open(vendor_id: String = "wagon_vendor") -> void:
	_vendor_id = vendor_id
	_apply_vendor()
	_open = true
	visible = true
	_refresh()


func _apply_vendor() -> void:
	_vendor_name = _vendor_id
	_buys_loot = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(VENDORS_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		return
	for entry in parsed:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if str(entry.get("id", "")) != _vendor_id:
			continue
		_vendor_name = str(entry.get("name", _vendor_id))
		_buys_loot = bool(entry.get("buys_loot", true))
		return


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
	_body.add_child(_label(_vendor_name))
	_body.add_child(_label("Copper: %s" % stats.copper))
	_body.add_child(_label("Buy"))
	for item_id in stats.vendor_stock_ids(_vendor_id):
		var item: Dictionary = stats.item_def(item_id)
		var price := int(item.get("value_copper", 0))
		var button := Button.new()
		button.text = "Buy %s (%s copper)" % [item.get("name", item_id), price]
		button.pressed.connect(_buy.bind(item_id))
		_body.add_child(button)
	if _buys_loot:
		_body.add_child(_label("Sell"))
		for item_id in stats.bag_ids():
			var item: Dictionary = stats.item_def(item_id)
			var item_type := str(item.get("type", ""))
			if item_type != "loot" and item_type != "loot_quest":
				continue
			var count: int = stats.item_count(item_id)
			var price := int(item.get("value_copper", 0))
			var button := Button.new()
			button.text = "Sell %s x%s (%s copper)" % [item.get("name", item_id), count, price]
			button.pressed.connect(_sell.bind(item_id))
			_body.add_child(button)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.pressed.connect(close)
	_body.add_child(close_button)


func _buy(item_id: String) -> void:
	var stats := _stats()
	if stats == null:
		return
	var item: Dictionary = stats.item_def(item_id)
	var price := int(item.get("value_copper", 0))
	if not stats.spend_copper(price):
		return
	stats.add_item(item_id, 1)
	Audio.play_sfx("vendor_buy")


func _sell(item_id: String) -> void:
	var stats := _stats()
	if stats == null:
		return
	var item: Dictionary = stats.item_def(item_id)
	if not stats.remove_item(item_id, 1):
		return
	stats.add_copper(int(item.get("value_copper", 0)))
	Audio.play_sfx("vendor_sell")


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _stats() -> Node:
	return get_parent().get_node_or_null("PlayerStats")
