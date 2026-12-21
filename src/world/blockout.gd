extends Node3D

@export var blockout_path: String = ""


func _ready() -> void:
	if blockout_path.is_empty():
		push_error("Blockout path is empty")
		return
	var file := FileAccess.open(blockout_path, FileAccess.READ)
	if file == null:
		push_error("Could not read blockout at %s" % blockout_path)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Blockout root must be an object")
		return
	var data: Dictionary = parsed
	_place_spawn(data)
	for entry in data.get("volumes", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_volume(entry)


func _place_spawn(data: Dictionary) -> void:
	if not data.has("spawn"):
		return
	var player := get_parent().get_node_or_null("Player")
	if player == null:
		return
	var spawn: Dictionary = data["spawn"]
	var at: Array = spawn["position"]
	player.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	if spawn.has("yaw_deg"):
		player.rotation_degrees.y = float(spawn["yaw_deg"])


func _add_volume(volume: Dictionary) -> void:
	var center: Array = volume["position"]
	var extents: Array = volume["size"]
	var size := Vector3(float(extents[0]), float(extents[1]), float(extents[2]))
	var origin := Vector3(float(center[0]), float(center[1]), float(center[2]))
	var has_collision := bool(volume.get("collision", true))
	var root: Node3D
	if has_collision:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 1
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		root = body
	else:
		root = Node3D.new()
	root.name = str(volume.get("id", "volume"))
	root.position = origin
	if volume.has("rotation_deg"):
		var rotation_deg: Array = volume["rotation_deg"]
		root.rotation_degrees = Vector3(
			float(rotation_deg[0]),
			float(rotation_deg[1]),
			float(rotation_deg[2])
		)
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(str(volume.get("color", "#888888")))
	material.roughness = 0.92
	mesh_node.material_override = material
	root.add_child(mesh_node)
	var label_text := str(volume.get("label", ""))
	if not label_text.is_empty():
		var label := Label3D.new()
		label.text = label_text
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(0.0, size.y * 0.5 + 1.5, 0.0)
		label.font_size = 64
		label.pixel_size = 0.012
		label.outline_size = 10
		root.add_child(label)
	add_child(root)
