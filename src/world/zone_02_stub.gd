extends Node3D

const Game := preload("res://src/scripts/core/game_state_lookup.gd")
const ZonePortalScene := preload("res://src/scenes/core/zone_portal.tscn")
const SpawnPointScript := preload("res://src/scripts/core/spawn_point.gd")

@export var zone_path: String = ""


func _ready() -> void:
	if zone_path.is_empty():
		push_error("Zone path is empty")
		_notify_ready("")
		return
	var file := FileAccess.open(zone_path, FileAccess.READ)
	if file == null:
		push_error("Could not read zone at %s" % zone_path)
		_notify_ready("")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Zone root must be an object")
		_notify_ready("")
		return
	var data: Dictionary = parsed
	_place_player(data)
	_add_ground(data.get("ground", {}))
	for entry in data.get("spawn_points", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_spawn_point(entry)
	for entry in data.get("portals", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_portal(entry)
	_notify_ready(str(data.get("id", "")))


func _notify_ready(zone_id: String) -> void:
	var scene := get_tree().current_scene
	var scene_path := ""
	if scene != null:
		scene_path = scene.scene_file_path
	Game.notify_zone_ready(zone_id, scene_path)


func _place_player(data: Dictionary) -> void:
	if not data.has("spawn"):
		return
	var player := get_parent().get_node_or_null("Player")
	if player == null:
		return
	var spawn: Dictionary = data["spawn"]
	player.position = _vec(spawn["position"])
	var yaw := 0.0
	if spawn.has("yaw_deg"):
		yaw = deg_to_rad(float(spawn["yaw_deg"]))
		player.rotation.y = yaw
	var respawn_at: Vector3 = player.global_position
	var respawn_yaw := yaw
	if data.has("respawn"):
		var respawn: Dictionary = data["respawn"]
		respawn_at = _vec(respawn["position"])
		if respawn.has("yaw_deg"):
			respawn_yaw = deg_to_rad(float(respawn["yaw_deg"]))
	if player.has_method("remember_respawn"):
		player.remember_respawn(respawn_at, respawn_yaw)


func _add_ground(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.position = _vec(entry["position"])
	var size := _vec(entry["size"])
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	body.add_child(shape_node)
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(str(entry.get("color", "#7a8f62")))
	material.roughness = 0.92
	mesh_node.material_override = material
	body.add_child(mesh_node)
	add_child(body)


func _add_spawn_point(entry: Dictionary) -> void:
	var spawn := Marker3D.new()
	spawn.set_script(SpawnPointScript)
	spawn.name = str(entry.get("id", "spawn_point"))
	spawn.set("spawn_id", str(entry.get("id", "")))
	spawn.position = _vec(entry["position"])
	if entry.has("yaw_deg"):
		spawn.rotation.y = deg_to_rad(float(entry["yaw_deg"]))
	add_child(spawn)
	spawn.add_to_group("spawn_point")


func _add_portal(entry: Dictionary) -> void:
	var portal := ZonePortalScene.instantiate()
	portal.name = str(entry.get("id", "portal"))
	portal.position = _vec(entry["position"])
	portal.set("target_zone_path", str(entry.get("target_zone_path", "")))
	portal.set("target_spawn_id", str(entry.get("target_spawn_id", "")))
	portal.set("portal_label", str(entry.get("label", "Portal")))
	add_child(portal)


func _vec(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))
