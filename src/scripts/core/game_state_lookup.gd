extends RefCounted

const STATE_SCRIPT := "res://src/scripts/core/game_state.gd"


static func state() -> Node:
	var loop := Engine.get_main_loop()
	if loop == null:
		return null
	var tree := loop as SceneTree
	if tree == null or tree.root == null:
		return null
	var existing := tree.root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var script: Script = load(STATE_SCRIPT)
	if script == null:
		return null
	var node: Node = script.new()
	node.name = "GameState"
	tree.root.add_child(node)
	return node


static func capture_from_player() -> void:
	var node := state()
	if node != null and node.has_method("capture_from_player"):
		node.capture_from_player()


static func notify_zone_ready(zone_id: String, zone_path: String) -> void:
	var node := state()
	if node != null and node.has_method("notify_zone_ready"):
		node.notify_zone_ready(zone_id, zone_path)


static func travel_to(zone_path: String, spawn_id: String) -> void:
	var node := state()
	if node != null and node.has_method("travel_to"):
		node.travel_to(zone_path, spawn_id)


static func is_traveling() -> bool:
	var node := state()
	if node == null or not node.has_method("is_traveling"):
		return false
	return bool(node.is_traveling())
