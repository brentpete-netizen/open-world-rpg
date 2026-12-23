extends Node3D

var item_id := ""
var respawn_s := 0.0
var _ready_to_gather := true
var _visual: Node3D
var _label: Label3D


func setup(entry: Dictionary, visual: Node3D, label_text: String) -> void:
	item_id = str(entry.get("item_id", ""))
	respawn_s = float(entry.get("respawn_s", 0.0))
	_visual = visual
	add_to_group("interactable")
	set_meta("interact_id", "gather:%s" % str(entry.get("id", name)))
	set_meta("gatherable", true)
	if visual != null:
		add_child(visual)
	var body := StaticBody3D.new()
	body.name = "GatherBody"
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	shape_node.shape = shape
	shape_node.position = Vector3(0.0, 0.6, 0.0)
	body.add_child(shape_node)
	add_child(body)
	_label = Label3D.new()
	_label.text = label_text
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 1.4, 0.0)
	_label.font_size = 42
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.no_depth_test = true
	add_child(_label)


func try_gather(player: Node) -> bool:
	if not _ready_to_gather or item_id.is_empty() or player == null:
		return false
	var stats := player.get_node_or_null("PlayerStats")
	if stats == null or not stats.has_method("add_item"):
		return false
	stats.add_item(item_id, 1)
	_ready_to_gather = false
	_set_shown(false)
	if respawn_s > 0.0:
		get_tree().create_timer(respawn_s).timeout.connect(_respawn)
	return true


func _respawn() -> void:
	if not is_instance_valid(self):
		return
	_ready_to_gather = true
	_set_shown(true)


func _set_shown(shown: bool) -> void:
	visible = shown
	if shown:
		add_to_group("interactable")
	elif is_in_group("interactable"):
		remove_from_group("interactable")
	if _label != null:
		_label.visible = shown
