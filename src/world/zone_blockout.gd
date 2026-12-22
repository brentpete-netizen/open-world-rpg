extends Node3D

const EnemyScript := preload("res://src/combat/enemy.gd")
const ShadeScript := preload("res://src/world/shade_zone.gd")

@export var zone_path: String = ""


func _ready() -> void:
	if zone_path.is_empty():
		push_error("Zone path is empty")
		return
	var file := FileAccess.open(zone_path, FileAccess.READ)
	if file == null:
		push_error("Could not read zone at %s" % zone_path)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Zone root must be an object")
		return
	var data: Dictionary = parsed
	_place_player(data)
	for entry in data.get("volumes", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_volume(entry)
	_add_trees(data)
	_add_safe_zone(data.get("safe_zone", {}))
	for entry in data.get("portals", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_portal(entry)
	_spawn_enemies(data.get("spawns", []))


func _place_player(data: Dictionary) -> void:
	if not data.has("spawn"):
		return
	var player := get_parent().get_node_or_null("Player")
	if player == null:
		return
	var spawn: Dictionary = data["spawn"]
	var at: Array = spawn["position"]
	player.position = _vec(at)
	var yaw := 0.0
	if spawn.has("yaw_deg"):
		yaw = deg_to_rad(float(spawn["yaw_deg"]))
		player.rotation.y = yaw
	if player.has_method("remember_spawn"):
		player.remember_spawn(player.global_position, yaw)


func _add_volume(entry: Dictionary) -> void:
	var shape_name := str(entry.get("shape", "box"))
	if shape_name == "ramp":
		_add_ramp(entry)
		return
	var position := _vec(entry["position"])
	var has_collision := bool(entry.get("collision", true))
	var root: Node3D
	if has_collision:
		var body := StaticBody3D.new()
		var shape_node := CollisionShape3D.new()
		shape_node.shape = _collision_shape(entry)
		body.add_child(shape_node)
		root = body
	else:
		root = Node3D.new()
	root.name = str(entry.get("id", "volume"))
	root.position = position
	if entry.has("rotation_deg"):
		var rotation_deg: Array = entry["rotation_deg"]
		root.rotation_degrees = Vector3(
			float(rotation_deg[0]), float(rotation_deg[1]), float(rotation_deg[2])
		)
	root.add_child(_mesh_for(entry))
	_add_label(root, str(entry.get("label", "")), _top_offset(entry))
	if entry.has("interact"):
		root.add_to_group("interactable")
		root.set_meta("interact_id", str(entry["interact"]))
	add_child(root)


func _add_ramp(entry: Dictionary) -> void:
	var start := _vec(entry["from"])
	var finish := _vec(entry["to"])
	var body := StaticBody3D.new()
	body.name = str(entry.get("id", "ramp"))
	body.position = (start + finish) * 0.5
	add_child(body)
	if finish.distance_squared_to(start) > 0.01:
		body.look_at(finish, Vector3.UP)
	var length := start.distance_to(finish)
	var width := float(entry.get("width", 6.0))
	var thickness := float(entry.get("thickness", 1.0))
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, thickness, length)
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	mesh_node.material_override = _material(str(entry.get("color", "#888888")))
	body.add_child(mesh_node)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	shape_node.shape = shape
	body.add_child(shape_node)


func _add_trees(data: Dictionary) -> void:
	var height := float(data.get("tree_height", 8.0))
	var radius := float(data.get("tree_radius", 0.7))
	var shade_radius := float(data.get("shade_radius", 4.0))
	for entry in data.get("trees", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var base := _vec(entry["position"])
		var body := StaticBody3D.new()
		body.position = base + Vector3(0.0, height * 0.5, 0.0)
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius * 1.35
		mesh.height = height
		var mesh_node := MeshInstance3D.new()
		mesh_node.mesh = mesh
		mesh_node.material_override = _material("#2f6b45")
		body.add_child(mesh_node)
		var shape_node := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		shape_node.shape = shape
		body.add_child(shape_node)
		var area := Area3D.new()
		area.set_script(ShadeScript)
		area.position = Vector3(0.0, -height * 0.5, 0.0)
		var area_shape_node := CollisionShape3D.new()
		var area_shape := SphereShape3D.new()
		area_shape.radius = shade_radius
		area_shape_node.shape = area_shape
		area.add_child(area_shape_node)
		body.add_child(area)
		add_child(body)
	if not data.get("trees", []).is_empty():
		var marker := Node3D.new()
		marker.position = Vector3(0.0, height + 1.5, 0.0)
		_add_label(marker, "Pine Forest", 0.0)
		add_child(marker)


func _add_safe_zone(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var radius := float(entry["radius"])
	var area := Area3D.new()
	area.name = "SafeZone"
	area.position = _vec(entry["position"])
	area.add_to_group("safe_zone")
	area.set_meta("radius", radius)
	area.monitoring = false
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.08
	disc.mesh = mesh
	disc.position = Vector3(0.0, 0.05, 0.0)
	var material := _material("#d8c07a")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.28
	disc.material_override = material
	area.add_child(disc)
	add_child(area)


func _add_portal(entry: Dictionary) -> void:
	var root := StaticBody3D.new()
	root.name = str(entry.get("id", "portal"))
	root.position = _vec(entry["position"])
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.4, 6.0, 6.0)
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	mesh_node.position = Vector3(0.0, 3.0, 0.0)
	mesh_node.material_override = _material("#6b4c9a")
	root.add_child(mesh_node)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	shape_node.shape = shape
	shape_node.position = mesh_node.position
	root.add_child(shape_node)
	_add_label(root, str(entry.get("label", "Portal")), 7.2)
	add_child(root)


func _spawn_enemies(spawns: Array) -> void:
	var rows: Dictionary = EnemyScript.load_rows()
	var combat: Dictionary = EnemyScript.load_combat()
	for entry in spawns:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var enemy_id := str(entry["enemy_id"])
		if not rows.has(enemy_id):
			push_error("Missing enemy row %s" % enemy_id)
			continue
		var enemy := CharacterBody3D.new()
		enemy.set_script(EnemyScript)
		enemy.configure(rows[enemy_id], combat, entry)
		enemy.position = _vec(entry["position"])
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.4
		mesh.height = 1.6
		var mesh_node := MeshInstance3D.new()
		mesh_node.mesh = mesh
		mesh_node.position = Vector3(0.0, 0.9, 0.0)
		mesh_node.material_override = _material(_enemy_color(enemy_id))
		enemy.add_child(mesh_node)
		var shape_node := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.6
		shape_node.shape = shape
		shape_node.position = mesh_node.position
		enemy.add_child(shape_node)
		add_child(enemy)


func _enemy_color(enemy_id: String) -> String:
	match enemy_id:
		"badger_01":
			return "#8a5a32"
		"wolf_01":
			return "#b7bcc2"
		"wolf_alpha":
			return "#4e5964"
		"big_bad_01":
			return "#6e2e2e"
		_:
			return "#cccccc"


func _mesh_for(entry: Dictionary) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var shape_name := str(entry.get("shape", "box"))
	var size := _vec(entry.get("size", [1, 1, 1]))
	if shape_name == "cylinder":
		var mesh := CylinderMesh.new()
		mesh.top_radius = size.x
		mesh.bottom_radius = size.x
		mesh.height = size.y
		mesh_node.mesh = mesh
	else:
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh_node.mesh = mesh
	mesh_node.material_override = _material(str(entry.get("color", "#888888")))
	return mesh_node


func _collision_shape(entry: Dictionary) -> Shape3D:
	var size := _vec(entry.get("size", [1, 1, 1]))
	if str(entry.get("shape", "box")) == "cylinder":
		var shape := CylinderShape3D.new()
		shape.radius = size.x
		shape.height = size.y
		return shape
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


func _top_offset(entry: Dictionary) -> float:
	var size := _vec(entry.get("size", [1, 1, 1]))
	return size.y * 0.5 + 1.2


func _add_label(parent: Node3D, text: String, height: float) -> void:
	if text.is_empty():
		return
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0, height, 0.0)
	label.font_size = 64
	label.pixel_size = 0.012
	label.outline_size = 10
	parent.add_child(label)


func _material(hex_color: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(hex_color)
	material.roughness = 0.92
	return material


func _vec(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))
