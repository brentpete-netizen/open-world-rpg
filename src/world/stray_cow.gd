extends CharacterBody3D

const VisualModels := preload("res://src/world/visual_models.gd")
const ActorVisual := preload("res://src/world/actor_visual.gd")

var cow_id := ""
var follow_range_m := 0.0
var follow_speed_mps := 0.0
var item_id := ""
var quest_id := ""
var gravity_accel := 9.8
var home := Vector3.ZERO
var penned := false
var _following := false

var _visual: Node3D
var _label: Label3D


func setup(entry: Dictionary, rules: Dictionary, combat: Dictionary) -> void:
	cow_id = str(entry.get("id", "stray_cow"))
	follow_range_m = float(rules.get("follow_range_m", 0.0))
	follow_speed_mps = float(rules.get("follow_speed_mps", 0.0))
	item_id = str(rules.get("item_id", ""))
	quest_id = str(rules.get("quest_id", ""))
	gravity_accel = float(combat.get("enemy_gravity", 9.8))
	add_to_group("stray_cow")
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.4
	_label = Label3D.new()
	_label.text = str(entry.get("label", "Stray Cow"))
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 2.2, 0.0)
	_label.font_size = 42
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.no_depth_test = true
	add_child(_label)
	_add_body()
	_add_visual()
	home = global_position


func pen() -> void:
	if penned:
		return
	penned = true
	velocity = Vector3.ZERO
	if _label != null:
		_label.text = "Penned Cow"


func _physics_process(delta: float) -> void:
	if penned:
		velocity.x = 0.0
		velocity.z = 0.0
		_apply_gravity(delta)
		move_and_slide()
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	_update_follow(player)
	if _following and player != null:
		_move_toward(player.global_position)
		_try_pen()
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	_apply_gravity(delta)
	move_and_slide()
	if _visual != null and _visual.has_method("set_moving"):
		var moving := Vector2(velocity.x, velocity.z).length() > 0.15
		_visual.set_moving(moving, false)


func _update_follow(player: Node3D) -> void:
	if player == null or follow_range_m <= 0.0 or item_id.is_empty():
		_following = false
		return
	var stats := player.get_node_or_null("PlayerStats")
	if stats == null or stats.item_count(item_id) <= 0:
		_following = false
		return
	if global_position.distance_to(player.global_position) <= follow_range_m:
		_following = true


func _move_toward(target: Vector3) -> void:
	var flat := Vector3(target.x, global_position.y, target.z)
	var offset := flat - global_position
	if offset.length() <= 1.4:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var direction := offset.normalized()
	velocity.x = direction.x * follow_speed_mps
	velocity.z = direction.z * follow_speed_mps
	if offset.length() > 0.05:
		look_at(flat, Vector3.UP)


func _try_pen() -> void:
	for node in get_tree().get_nodes_in_group("cow_pen"):
		if node.has_method("try_accept"):
			node.try_accept(self)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity_accel * delta
	else:
		velocity.y = 0.0


func _add_body() -> void:
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.5
	shape_node.shape = shape
	shape_node.position = Vector3(0.0, 0.75, 0.0)
	add_child(shape_node)


func _add_visual() -> void:
	var models := VisualModels.load_models()
	var entry: Dictionary = models.get("cow", {})
	if str(entry.get("path", "")).is_empty():
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.45
		mesh.height = 1.5
		var mesh_node := MeshInstance3D.new()
		mesh_node.mesh = mesh
		mesh_node.position = Vector3(0.0, 0.75, 0.0)
		add_child(mesh_node)
		return
	_visual = Node3D.new()
	_visual.set_script(ActorVisual)
	_visual.name = "ActorVisual"
	add_child(_visual)
	_visual.setup(entry)
	var box := VisualModels.model_bounds(_visual)
	if box.size != Vector3.ZERO and _label != null:
		_label.position.y = box.position.y + box.size.y + 0.35
