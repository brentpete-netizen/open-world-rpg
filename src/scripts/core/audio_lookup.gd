extends RefCounted

const MANAGER_SCRIPT := "res://src/scripts/core/audio_manager.gd"


static func manager() -> Node:
	var loop := Engine.get_main_loop()
	if loop == null:
		return null
	var tree := loop as SceneTree
	if tree == null or tree.root == null:
		return null
	var existing := tree.root.get_node_or_null("AudioManager")
	if existing != null:
		return existing
	var script: Script = load(MANAGER_SCRIPT)
	if script == null:
		return null
	var node: Node = script.new()
	node.name = "AudioManager"
	tree.root.add_child(node)
	return node


static func play_sfx(id: String) -> void:
	var node := manager()
	if node != null and node.has_method("play_sfx"):
		node.play_sfx(id)


static func audio_data() -> Dictionary:
	var node := manager()
	if node == null or not node.has_method("audio_data"):
		return {}
	var data: Variant = node.audio_data()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return data


static func make_looping_stream(path: String) -> AudioStream:
	var node := manager()
	if node == null or not node.has_method("make_looping_stream"):
		return null
	return node.make_looping_stream(path)


static func attach_loop_3d(parent: Node3D, entry: Dictionary, local_position: Vector3 = Vector3.ZERO) -> AudioStreamPlayer3D:
	var node := manager()
	if node == null or not node.has_method("attach_loop_3d"):
		return null
	return node.attach_loop_3d(parent, entry, local_position)


static func get_volume(bus_name: String) -> float:
	var node := manager()
	if node == null or not node.has_method("get_volume"):
		return 1.0
	return float(node.get_volume(bus_name))


static func set_volume(bus_name: String, linear: float) -> void:
	var node := manager()
	if node != null and node.has_method("set_volume"):
		node.set_volume(bus_name, linear)
