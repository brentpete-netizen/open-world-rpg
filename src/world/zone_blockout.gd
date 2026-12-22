extends Node3D

const EnemyScript := preload("res://src/combat/enemy.gd")
const SpawnerScript := preload("res://src/combat/enemy_spawner.gd")
const ShadeScript := preload("res://src/world/shade_zone.gd")
const VisualModels := preload("res://src/world/visual_models.gd")
const ActorVisual := preload("res://src/world/actor_visual.gd")
const Audio := preload("res://src/scripts/core/audio_lookup.gd")
const Game := preload("res://src/scripts/core/game_state_lookup.gd")
const ZonePortalScene := preload("res://src/scenes/core/zone_portal.tscn")
const SpawnPointScript := preload("res://src/scripts/core/spawn_point.gd")
const ATMOSPHERE_PATH := "res://data/atmosphere.json"
const COMBAT_PATH := "res://data/combat.json"

@export var zone_path: String = ""

var _models: Dictionary = {}
var _atmosphere: Dictionary = {}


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
	_models = VisualModels.load_models()
	_atmosphere = _load_atmosphere()
	var data: Dictionary = parsed
	_place_player(data)
	for entry in data.get("volumes", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_volume(entry)
	_add_trees(data)
	_add_rocks(data.get("rocks", []), float(_models.get("rock_scale", 1.0)))
	_add_rocks(data.get("boulders", []), float(_models.get("boulder_scale", 1.0)))
	_add_safe_zone(data.get("safe_zone", {}))
	for entry in data.get("portals", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_portal(entry)
	for entry in data.get("spawn_points", []):
		if typeof(entry) == TYPE_DICTIONARY:
			_add_spawn_point(entry)
	_spawn_enemies(data.get("spawns", []))
	_notify_ready(str(data.get("id", "")))


func _load_atmosphere() -> Dictionary:
	var file := FileAccess.open(ATMOSPHERE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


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
	var at: Array = spawn["position"]
	player.position = _vec(at)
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
	elif player.has_method("remember_spawn"):
		player.remember_spawn(respawn_at, respawn_yaw)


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
	if str(entry.get("id", "")) == "campfire":
		_add_campfire_light(root)
		_try_campfire_visual(root)
	if str(entry.get("id", "")).begins_with("berry_row_"):
		_hide_mesh_children(root)
		_scatter_berry_plants(root, entry)
	add_child(root)
	if str(entry.get("id", "")) == "campfire":
		_try_positional_loop(root, "campfire")
	if str(entry.get("id", "")) == "stream":
		_try_stream_loops(root, entry)
	_try_npc_visual(root, str(entry.get("id", "")))
	_raise_npc_label(root)


func _try_npc_visual(root: Node3D, volume_id: String) -> void:
	var npcs: Dictionary = _models.get("npcs", {})
	if not npcs.has(volume_id):
		return
	var entry: Dictionary = npcs[volume_id]
	if str(entry.get("path", "")).is_empty():
		return
	if volume_id != "wagon_vendor":
		_hide_mesh_children(root)
	var visual := Node3D.new()
	visual.set_script(ActorVisual)
	visual.name = "ActorVisual"
	root.add_child(visual)
	visual.setup(entry)


func _raise_npc_label(root: Node3D) -> void:
	var visual := root.get_node_or_null("ActorVisual") as Node3D
	if visual == null:
		return
	var label := _label_child(root)
	if label == null:
		return
	var box := VisualModels.model_bounds(visual)
	if box.size == Vector3.ZERO:
		return
	var combat_file := FileAccess.open(COMBAT_PATH, FileAccess.READ)
	if combat_file == null:
		return
	var parsed: Variant = JSON.parse_string(combat_file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var clearance := float((parsed as Dictionary)["nameplate_clearance_m"])
	label.position.y = visual.position.y + box.position.y + box.size.y + clearance
	label.no_depth_test = true


func _label_child(root: Node) -> Label3D:
	for child in root.get_children():
		if child is Label3D:
			return child as Label3D
	return null


func _scatter_berry_plants(root: Node3D, entry: Dictionary) -> void:
	var plants: Dictionary = _models.get("berry_plants", {})
	var paths: Array = plants.get("paths", [])
	if paths.is_empty():
		return
	var count := maxi(int(plants.get("count_per_row", 1)), 1)
	var scale := float(plants.get("scale", 1.0))
	var size := _vec(entry.get("size", [1, 1, 1]))
	for i in count:
		var path := str(paths[i % paths.size()])
		var plant := VisualModels.instantiate_path(path)
		if plant == null:
			continue
		var t := 0.5
		if count > 1:
			t = float(i) / float(count - 1)
		plant.position = Vector3((t - 0.5) * size.x * 0.86, -size.y * 0.5, 0.0)
		_scatter_visual(plant, scale)
		root.add_child(plant)


func _try_campfire_visual(root: Node3D) -> void:
	var entry: Dictionary = _models.get("campfire", {})
	if str(entry.get("path", "")).is_empty():
		return
	var model := VisualModels.instantiate_path(str(entry["path"]))
	if model == null:
		return
	_hide_mesh_children(root)
	VisualModels.apply_transform(model, entry)
	root.add_child(model)
	_brighten_fire(model)


func _try_positional_loop(root: Node3D, slot: String) -> void:
	var positional: Dictionary = Audio.audio_data().get("positional", {})
	var entry: Dictionary = positional.get(slot, {})
	Audio.attach_loop_3d(root, entry)


func _try_stream_loops(root: Node3D, volume: Dictionary) -> void:
	var positional: Dictionary = Audio.audio_data().get("positional", {})
	var entry: Dictionary = positional.get("stream", {})
	if entry.is_empty():
		return
	var count := maxi(int(entry.get("emitter_count", 1)), 1)
	var size := _vec(volume.get("size", [1, 1, 1]))
	for i in count:
		var t := 0.5
		if count > 1:
			t = float(i) / float(count - 1)
		var local := Vector3((t - 0.5) * size.x, 0.0, 0.0)
		Audio.attach_loop_3d(root, entry, local)


func _add_campfire_light(root: Node3D) -> void:
	var camp: Dictionary = _atmosphere.get("campfire", {})
	if camp.is_empty():
		return
	var light := OmniLight3D.new()
	light.name = "CampfireLight"
	light.position = Vector3(0.0, float(camp["height_m"]), 0.0)
	light.light_color = Color(
		float(camp["color"][0]), float(camp["color"][1]), float(camp["color"][2])
	)
	light.light_energy = float(camp["day_energy"])
	light.omni_range = float(camp["range_m"])
	light.shadow_enabled = true
	light.add_to_group("campfire_light")
	root.add_child(light)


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
	mesh_node.position = Vector3(0.0, -thickness * 0.5, 0.0)
	mesh_node.material_override = _material(str(entry.get("color", "#888888")))
	body.add_child(mesh_node)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	shape_node.shape = shape
	shape_node.position = mesh_node.position
	body.add_child(shape_node)


func _add_trees(data: Dictionary) -> void:
	var height := float(data.get("tree_height", 8.0))
	var radius := float(data.get("tree_radius", 0.7))
	var shade_radius := float(data.get("shade_radius", 4.0))
	var tree_paths: Array = _models.get("trees", [])
	var tree_scale := float(_models.get("tree_scale", 1.0))
	var tree_index := 0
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
		if not tree_paths.is_empty():
			var path := str(tree_paths[tree_index % tree_paths.size()])
			var pine := VisualModels.instantiate_path(path)
			if pine != null:
				mesh_node.visible = false
				pine.position = Vector3(0.0, -height * 0.5, 0.0)
				_scatter_visual(pine, tree_scale)
				body.add_child(pine)
		add_child(body)
		tree_index += 1
	if not data.get("trees", []).is_empty():
		var marker := Node3D.new()
		marker.position = Vector3(0.0, height + 1.5, 0.0)
		_add_label(marker, "Pine Forest", 0.0)
		add_child(marker)


func _add_rocks(entries: Array, base_scale: float) -> void:
	var rock_paths: Array = _models.get("rocks", [])
	if rock_paths.is_empty():
		return
	var rock_index := 0
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var path := str(rock_paths[rock_index % rock_paths.size()])
		var rock := VisualModels.instantiate_path(path)
		if rock == null:
			continue
		var root := Node3D.new()
		root.position = _vec(entry["position"])
		_scatter_visual(rock, base_scale)
		root.add_child(rock)
		add_child(root)
		rock_index += 1


func _scatter_visual(node: Node3D, base_scale: float) -> void:
	var scale_min := float(_models.get("scatter_scale_min", 0.85))
	var scale_max := float(_models.get("scatter_scale_max", 1.15))
	var varied := base_scale * randf_range(scale_min, scale_max)
	node.scale = Vector3.ONE * varied
	node.rotation_degrees.y = randf() * 360.0


func _hide_mesh_children(root: Node) -> void:
	for child in root.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false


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
	var target_zone := str(entry.get("target_zone_path", ""))
	if not target_zone.is_empty():
		_add_zone_portal(entry, target_zone)
		return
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


func _add_zone_portal(entry: Dictionary, target_zone: String) -> void:
	var portal := ZonePortalScene.instantiate()
	portal.name = str(entry.get("id", "portal"))
	portal.position = _vec(entry["position"])
	portal.set("target_zone_path", target_zone)
	portal.set("target_spawn_id", str(entry.get("target_spawn_id", "")))
	portal.set("portal_label", str(entry.get("label", "Portal")))
	add_child(portal)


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
		var spawner := Node3D.new()
		spawner.set_script(SpawnerScript)
		spawner.position = _vec(entry["position"])
		add_child(spawner)
		spawner.setup(rows[enemy_id], combat, entry, _enemy_color(enemy_id))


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
	label.no_depth_test = true
	parent.add_child(label)


func _brighten_fire(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			for i in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(i)
				if material == null or str(material.resource_name) != "Fire":
					continue
				var glow := material.duplicate()
				if glow is StandardMaterial3D:
					var fire := glow as StandardMaterial3D
					var camp: Dictionary = _atmosphere.get("campfire", {})
					var color: Array = camp.get("color", [1.0, 0.55, 0.22])
					fire.emission_enabled = true
					fire.emission = Color(float(color[0]), float(color[1]), float(color[2]))
					fire.emission_energy_multiplier = float(camp.get("fire_emission_energy", 1.0))
					mesh.set_surface_override_material(i, fire)
	for child in node.get_children():
		_brighten_fire(child)


func _material(hex_color: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(hex_color)
	material.roughness = 0.92
	return material


func _vec(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))
