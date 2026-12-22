extends RefCounted

const MODELS_PATH := "res://data/models.json"


static func load_models() -> Dictionary:
	var file := FileAccess.open(MODELS_PATH, FileAccess.READ)
	if file == null:
		push_error("Missing model map at %s" % MODELS_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Model map must be a JSON object")
		return {}
	return parsed


static func instantiate_path(path: String) -> Node3D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var packed: Resource = load(path)
	if packed == null or not (packed is PackedScene):
		return null
	var node := (packed as PackedScene).instantiate()
	if node is Node3D:
		return node as Node3D
	var wrap := Node3D.new()
	wrap.add_child(node)
	return wrap


static func model_bounds(node: Node) -> AABB:
	return _merged_bounds(node, Transform3D.IDENTITY, false)


static func apply_transform(node: Node3D, entry: Dictionary) -> void:
	var scale := float(entry.get("scale", 1.0))
	node.scale = Vector3.ONE * scale
	node.rotation_degrees.y = float(entry.get("yaw_deg", 0.0))
	if entry.has("offset"):
		node.position = _vec(entry["offset"])


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null


static func find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var found := find_skeleton(child)
		if found != null:
			return found
	return null


static func ensure_animation_player(host: Node3D) -> AnimationPlayer:
	var player := find_animation_player(host)
	if player != null:
		return player
	player = AnimationPlayer.new()
	player.name = "AnimationPlayer"
	host.add_child(player)
	player.root_node = NodePath("..")
	return player


static func merge_animation_libraries(player: AnimationPlayer, paths: Array) -> void:
	for path_value in paths:
		var path := str(path_value)
		var source_root := instantiate_path(path)
		if source_root == null:
			continue
		var source := find_animation_player(source_root)
		if source != null:
			for lib_name in source.get_animation_library_list():
				var library := source.get_animation_library(lib_name)
				if library == null:
					continue
				var dest_name := str(lib_name)
				if dest_name.is_empty():
					dest_name = path.get_file().get_basename()
				if player.has_animation_library(dest_name):
					dest_name = "%s_%s" % [dest_name, path.get_file().get_basename()]
				player.add_animation_library(dest_name, library.duplicate(true))
		source_root.free()


static func resolve_animation(player: AnimationPlayer, wanted: String) -> String:
	if player == null or wanted.is_empty():
		return ""
	if player.has_animation(wanted):
		return wanted
	for lib_name in player.get_animation_library_list():
		var library := player.get_animation_library(lib_name)
		if library == null:
			continue
		for anim_name in library.get_animation_list():
			var clip := str(anim_name)
			if clip != wanted and not clip.ends_with("/" + wanted):
				continue
			if str(lib_name).is_empty():
				return clip
			return "%s/%s" % [lib_name, clip]
	return ""


static func play_clip(player: AnimationPlayer, wanted: String, restart: bool = false) -> void:
	if player == null:
		return
	var clip := resolve_animation(player, wanted)
	if clip.is_empty():
		return
	if player.current_animation == clip and player.is_playing() and not restart:
		return
	player.play(clip)


static func attach_greybox_spear(host: Node3D, spear: Dictionary) -> void:
	if spear.is_empty():
		return
	var spear_path := str(spear.get("path", ""))
	if not spear_path.is_empty():
		var model := instantiate_path(spear_path)
		if model != null:
			_parent_to_hand(host, model, spear)
			return
	var mesh := CylinderMesh.new()
	mesh.top_radius = float(spear.get("radius_m", 0.03))
	mesh.bottom_radius = mesh.top_radius
	mesh.height = float(spear.get("length_m", 1.55))
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "SpearGreybox"
	mesh_node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(str(spear.get("color", "#8a6232")))
	material.roughness = 0.88
	mesh_node.material_override = material
	if spear.has("rotation_deg"):
		var rotation_deg: Array = spear["rotation_deg"]
		mesh_node.rotation_degrees = Vector3(
			float(rotation_deg[0]), float(rotation_deg[1]), float(rotation_deg[2])
		)
	_parent_to_hand(host, mesh_node, spear)


static func _parent_to_hand(host: Node3D, item: Node3D, spear: Dictionary) -> void:
	if spear.has("offset"):
		item.position = _vec(spear["offset"])
	var bone := str(spear.get("attach_bone", ""))
	var skeleton := find_skeleton(host)
	if skeleton != null and not bone.is_empty() and skeleton.find_bone(bone) >= 0:
		var attachment := BoneAttachment3D.new()
		attachment.name = "SpearAttach"
		attachment.bone_name = bone
		skeleton.add_child(attachment)
		attachment.add_child(item)
		return
	host.add_child(item)


static func _merged_bounds(node: Node, parent_xform: Transform3D, started: bool) -> AABB:
	var xform := parent_xform
	if node is Node3D:
		xform = parent_xform * (node as Node3D).transform
	var box := AABB()
	var has_box := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		box = xform * (node as MeshInstance3D).get_aabb()
		has_box = true
	for child in node.get_children():
		var child_box := _merged_bounds(child, xform, false)
		if child_box.size == Vector3.ZERO:
			continue
		if not has_box:
			box = child_box
			has_box = true
		else:
			box = box.merge(child_box)
	if not has_box and not started:
		return AABB()
	return box


static func _vec(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))
