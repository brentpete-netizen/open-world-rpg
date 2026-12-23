extends Area3D

var item_id := ""
var quest_id := ""


func setup(rules: Dictionary) -> void:
	item_id = str(rules.get("item_id", ""))
	quest_id = str(rules.get("quest_id", ""))
	add_to_group("cow_pen")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func try_accept(cow: Node) -> void:
	if cow == null or not cow.is_in_group("stray_cow"):
		return
	if bool(cow.get("penned")):
		return
	if not _contains(cow as Node3D):
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var stats := player.get_node_or_null("PlayerStats")
	if stats == null or item_id.is_empty() or stats.item_count(item_id) <= 0:
		return
	if not stats.remove_item(item_id, 1):
		return
	if cow.has_method("pen"):
		cow.pen()
	var quests := player.get_node_or_null("QuestLog")
	if quests != null and quests.has_method("note_herd"):
		quests.note_herd(quest_id)


func _on_body_entered(body: Node) -> void:
	try_accept(body)


func _contains(body: Node3D) -> bool:
	if body == null:
		return false
	if overlaps_body(body):
		return true
	var shape_node := get_child(0) as CollisionShape3D
	if shape_node == null or not (shape_node.shape is BoxShape3D):
		return false
	var box := shape_node.shape as BoxShape3D
	var local := to_local(body.global_position)
	return absf(local.x) <= box.size.x * 0.5 and absf(local.z) <= box.size.z * 0.5
