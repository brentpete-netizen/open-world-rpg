extends Node

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_nearest()
		get_viewport().set_input_as_handled()


func ui_blocks_world() -> bool:
	var stats := get_parent().get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("is_dead") and stats.is_dead():
		return true
	for node_name in ["InventoryPanel", "DialoguePanel", "VendorPanel", "InnPanel", "PauseMenu"]:
		var panel := get_parent().get_node_or_null(node_name)
		if panel != null and panel.has_method("is_open") and panel.is_open():
			return true
	return false


func try_click(mouse_position: Vector2) -> bool:
	if ui_blocks_world():
		return true
	var camera := get_parent().get_node_or_null("SpringArm3D/Camera3D") as Camera3D
	if camera == null:
		return false
	var origin := camera.project_ray_origin(mouse_position)
	var normal := camera.project_ray_normal(mouse_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + normal * camera.far)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider := hit.collider as Node
	var target := _interactable_from(collider)
	if target == null:
		return false
	if not _in_range(target):
		return false
	_open(target)
	return true


func try_nearest() -> void:
	if ui_blocks_world():
		return
	var player := get_parent() as Node3D
	if player == null:
		return
	var nearest: Node3D = null
	var nearest_distance := INF
	for node in get_tree().get_nodes_in_group("interactable"):
		var target := node as Node3D
		if target == null or not _in_range(target):
			continue
		var distance := player.global_position.distance_to(target.global_position)
		if distance < nearest_distance:
			nearest = target
			nearest_distance = distance
	if nearest != null:
		_open(nearest)


func _open(target: Node) -> void:
	var interact_id := str(target.get_meta("interact_id", ""))
	_close_panels()
	if bool(target.get_meta("gatherable", false)) and target.has_method("try_gather"):
		target.try_gather(get_parent())
		return
	if _is_vendor(interact_id):
		var vendor := get_parent().get_node_or_null("VendorPanel")
		if vendor != null:
			vendor.open(interact_id)
		return
	var inn_data := _inn_data()
	if not inn_data.is_empty() and interact_id == str(inn_data.get("npc_id", "")):
		var inn := get_parent().get_node_or_null("InnPanel")
		if inn != null and inn.has_method("open"):
			inn.open(inn_data)
		return
	var dialogue := get_parent().get_node_or_null("DialoguePanel")
	if dialogue != null:
		dialogue.open_for_npc(interact_id)


func _is_vendor(interact_id: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vendors.json"))
	if typeof(parsed) != TYPE_ARRAY:
		return interact_id == "wagon_vendor"
	for entry in parsed:
		if typeof(entry) == TYPE_DICTIONARY and str(entry.get("id", "")) == interact_id:
			return true
	return false


func _inn_data() -> Dictionary:
	var zone := get_tree().current_scene
	if zone == null:
		return {}
	var blockout := zone.get_node_or_null("ZoneBlockout")
	if blockout == null:
		return {}
	var path := str(blockout.get("zone_path"))
	if path.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return (parsed as Dictionary).get("inn", {})


func _close_panels() -> void:
	for node_name in ["DialoguePanel", "VendorPanel", "InnPanel"]:
		var panel := get_parent().get_node_or_null(node_name)
		if panel != null and panel.has_method("close"):
			panel.close()


func _in_range(target: Node3D) -> bool:
	var player := get_parent() as Node3D
	var stats := get_parent().get_node_or_null("PlayerStats")
	if player == null or stats == null:
		return false
	return player.global_position.distance_to(target.global_position) <= stats.interact_range_m()


func _interactable_from(node: Node) -> Node3D:
	var current := node
	while current != null:
		if current.is_in_group("interactable"):
			return current as Node3D
		current = current.get_parent()
	return null
