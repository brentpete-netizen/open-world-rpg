extends CanvasLayer

const Audio := preload("res://src/scripts/core/audio_lookup.gd")

var _root: PanelContainer
var _status: Label
var _open := false
var _sliders: Dictionary = {}


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not _open and _other_panel_open():
			return
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func open() -> void:
	_open = true
	visible = true
	_status.text = ""
	_sync_sliders()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_open = false
	visible = false
	get_tree().paused = false


func is_open() -> bool:
	return _open


func _build() -> void:
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.offset_left = -180
	_root.offset_top = -210
	_root.offset_right = 180
	_root.offset_bottom = 210
	add_child(_root)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_root.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for bus_name in ["Master", "SFX", "Ambience"]:
		column.add_child(_volume_row(bus_name))
	column.add_child(_button("Save", _on_save))
	column.add_child(_button("Load", _on_load))
	column.add_child(_button("Quit", _on_quit))
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)


func _volume_row(bus_name: String) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var label := Label.new()
	label.text = "%s volume" % bus_name
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(_on_volume_changed.bind(bus_name))
	row.add_child(slider)
	_sliders[bus_name] = slider
	return row


func _sync_sliders() -> void:
	for bus_name in _sliders.keys():
		var slider: HSlider = _sliders[bus_name]
		slider.set_value_no_signal(Audio.get_volume(str(bus_name)))


func _on_volume_changed(value: float, bus_name: String) -> void:
	Audio.set_volume(bus_name, value)


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	return button


func _on_save() -> void:
	var save := _save()
	if save != null:
		save.save_game()
		_status.text = "Saved."


func _on_load() -> void:
	var save := _save()
	if save == null:
		return
	if save.load_game():
		_status.text = "Loaded."
		close()
	else:
		_status.text = "No save found."


func _on_quit() -> void:
	get_tree().quit()


func _other_panel_open() -> bool:
	for node_name in ["InventoryPanel", "DialoguePanel", "VendorPanel"]:
		var panel := get_parent().get_node_or_null(node_name)
		if panel != null and panel.has_method("is_open") and panel.is_open():
			return true
	return false


func _save() -> Node:
	return get_parent().get_node_or_null("SaveGame")
