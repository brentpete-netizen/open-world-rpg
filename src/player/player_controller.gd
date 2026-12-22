extends CharacterBody3D

const PLAYER_DATA_PATH := "res://data/player.json"
const COMBAT_PATH := "res://data/combat.json"
const VisualModels := preload("res://src/world/visual_models.gd")
const ActorVisual := preload("res://src/world/actor_visual.gd")

enum Hold { NONE, LEFT_PENDING, STEER, LOOK }

@onready var _spring_arm: SpringArm3D = $SpringArm3D

var _move_speed_mps := 0.0
var _turn_speed_deg_s := 0.0
var _jump_velocity := 0.0
var _gravity := 0.0
var _mouse_sensitivity := 0.0
var _pitch_min := 0.0
var _pitch_max := 0.0
var _rest_pitch := 0.0
var _steer_hold_s := 0.0
var _steer_drag_px := 0.0
var _camera_return_s := 0.0
var _yaw := 0.0
var _hold := Hold.NONE
var _press_seconds := 0.0
var _saved_mouse_position := Vector2.ZERO
var _return_tween: Tween
var current_target: Node3D = null
var auto_run_on := false
var _anim_move_threshold_mps := 0.0
var _target_sight_height_m := 0.0


func _ready() -> void:
	var data := _load_player_data()
	_move_speed_mps = float(data["move_speed_mps"])
	_turn_speed_deg_s = float(data["turn_speed_deg_s"])
	_jump_velocity = float(data["jump_velocity"])
	_gravity = float(data["gravity"])
	_mouse_sensitivity = float(data["mouse_sensitivity"])
	_pitch_min = deg_to_rad(float(data["pitch_min_deg"]))
	_pitch_max = deg_to_rad(float(data["pitch_max_deg"]))
	_rest_pitch = deg_to_rad(float(data["camera_pitch_deg"]))
	_steer_hold_s = float(data["steer_hold_s"])
	_steer_drag_px = float(data["steer_drag_px"])
	_camera_return_s = float(data["camera_return_s"])
	_anim_move_threshold_mps = float(data["anim_move_threshold_mps"])
	_target_sight_height_m = _load_sight_height()
	_spring_arm.spring_length = float(data["camera_distance_m"])
	_spring_arm.position.y = float(data["camera_height_m"])
	_spring_arm.rotation.x = _rest_pitch
	_spring_arm.rotation.y = 0.0
	_yaw = rotation.y
	add_to_group("player")
	_attach_visual()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var stats := get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("remember_spawn") and stats.spawn_position == Vector3.ZERO:
		stats.remember_spawn(global_position, rotation.y)
	if stats != null and stats.has_signal("died"):
		stats.died.connect(_on_died)
	var skill_bar := get_node_or_null("SkillBar")
	if skill_bar != null and skill_bar.has_signal("attacked"):
		skill_bar.attacked.connect(_on_attacked)


func _load_player_data() -> Dictionary:
	var file := FileAccess.open(PLAYER_DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Missing player data at %s" % PLAYER_DATA_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Player data must be a JSON object")
		return {}
	return parsed


func _process(_delta: float) -> void:
	if _hold != Hold.LEFT_PENDING:
		return
	var held_for := (Time.get_ticks_msec() / 1000.0) - _press_seconds
	if held_for >= _steer_hold_s:
		_begin_steer()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			if _hold != Hold.NONE:
				_cancel_hold()
				get_viewport().set_input_as_handled()


func _on_mouse_button(button: InputEventMouseButton) -> void:
	var interaction := get_node_or_null("Interaction")
	if interaction != null and interaction.has_method("ui_blocks_world") and interaction.ui_blocks_world():
		return
	if button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			if _hold != Hold.NONE:
				return
			_saved_mouse_position = button.position
			_press_seconds = Time.get_ticks_msec() / 1000.0
			_hold = Hold.LEFT_PENDING
		elif _hold == Hold.LEFT_PENDING:
			_hold = Hold.NONE
			_select_enemy_under_cursor(_saved_mouse_position)
		elif _hold == Hold.STEER:
			_release_cursor()
		else:
			return
		get_viewport().set_input_as_handled()
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		if button.pressed:
			if _hold != Hold.NONE:
				return
			_saved_mouse_position = button.position
			_begin_look()
		elif _hold == Hold.LOOK:
			_release_cursor()
			_swing_camera_back()
		else:
			return
		get_viewport().set_input_as_handled()
	elif button.button_index == MOUSE_BUTTON_XBUTTON1 and button.pressed:
		auto_run_on = not auto_run_on
		get_viewport().set_input_as_handled()


func _on_mouse_motion(motion: InputEventMouseMotion) -> void:
	if _hold == Hold.LEFT_PENDING:
		if motion.position.distance_to(_saved_mouse_position) >= _steer_drag_px:
			_begin_steer()
			_turn_heading(motion.relative)
		return
	if _hold == Hold.STEER:
		_turn_heading(motion.relative)
		get_viewport().set_input_as_handled()
	elif _hold == Hold.LOOK:
		_turn_camera(motion.relative)
		get_viewport().set_input_as_handled()


func _begin_steer() -> void:
	_stop_camera_return()
	_spring_arm.rotation.y = 0.0
	_hold = Hold.STEER
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _begin_look() -> void:
	_stop_camera_return()
	_hold = Hold.LOOK
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _turn_heading(relative: Vector2) -> void:
	_yaw -= relative.x * _mouse_sensitivity
	rotation.y = _yaw


func _turn_camera(relative: Vector2) -> void:
	_spring_arm.rotation.y -= relative.x * _mouse_sensitivity
	var pitch := _spring_arm.rotation.x - relative.y * _mouse_sensitivity
	_spring_arm.rotation.x = clampf(pitch, _pitch_min, _pitch_max)


func _release_cursor() -> void:
	_hold = Hold.NONE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.warp_mouse(_saved_mouse_position)


func _cancel_hold() -> void:
	var was_looking := _hold == Hold.LOOK
	if _hold == Hold.NONE:
		return
	if _hold == Hold.STEER or _hold == Hold.LOOK:
		_release_cursor()
	else:
		_hold = Hold.NONE
	if was_looking:
		_swing_camera_back()


func _swing_camera_back() -> void:
	_stop_camera_return()
	_return_tween = create_tween()
	_return_tween.set_parallel(true)
	_return_tween.tween_property(_spring_arm, "rotation:y", 0.0, _camera_return_s)
	_return_tween.tween_property(_spring_arm, "rotation:x", _rest_pitch, _camera_return_s)


func _stop_camera_return() -> void:
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
	_return_tween = null


func _on_died() -> void:
	_yaw = rotation.y
	auto_run_on = false
	clear_target()


func remember_respawn(at: Vector3, yaw: float) -> void:
	var stats := get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("remember_spawn"):
		stats.remember_spawn(at, yaw)


func remember_spawn(at: Vector3, yaw: float) -> void:
	var stats := get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("remember_spawn"):
		stats.remember_spawn(at, yaw)
	global_position = at
	rotation.y = yaw
	_yaw = yaw


func _select_enemy_under_cursor(mouse_position: Vector2) -> void:
	var interaction := get_node_or_null("Interaction")
	if interaction != null and interaction.has_method("try_click") and interaction.try_click(mouse_position):
		return
	var camera := $SpringArm3D/Camera3D as Camera3D
	var origin := camera.project_ray_origin(mouse_position)
	var normal := camera.project_ray_normal(mouse_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + normal * camera.far)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		clear_target()
		return
	var enemy := _enemy_from(hit.collider as Node)
	if enemy == null:
		clear_target()
		return
	set_current_target(enemy)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("target_cycle"):
		return
	var interaction := get_node_or_null("Interaction")
	if interaction != null and interaction.has_method("ui_blocks_world") and interaction.ui_blocks_world():
		return
	_cycle_target()
	get_viewport().set_input_as_handled()


func _load_sight_height() -> float:
	var file := FileAccess.open(COMBAT_PATH, FileAccess.READ)
	if file == null:
		push_error("Missing combat data at %s" % COMBAT_PATH)
		return 0.0
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Combat data must be a JSON object")
		return 0.0
	return float((parsed as Dictionary)["target_sight_height_m"])


func _cycle_target() -> void:
	var enemies := _enemies_in_sight()
	if enemies.is_empty():
		return
	enemies.sort_custom(_nearer_enemy)
	if current_target == null or not is_instance_valid(current_target) or not enemies.has(current_target):
		set_current_target(enemies[0])
		return
	var index := enemies.find(current_target)
	set_current_target(enemies[(index + 1) % enemies.size()])


func _nearer_enemy(a: Node3D, b: Node3D) -> bool:
	return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position)


func _enemies_in_sight() -> Array[Node3D]:
	var seen: Array[Node3D] = []
	var camera := $SpringArm3D/Camera3D as Camera3D
	if camera == null:
		return seen
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.get("hp") != null and float(enemy.get("hp")) <= 0.0:
			continue
		if _enemy_in_sight(camera, enemy):
			seen.append(enemy)
	return seen


func _enemy_in_sight(camera: Camera3D, enemy: Node3D) -> bool:
	var aim := enemy.global_position + Vector3(0.0, _target_sight_height_m, 0.0)
	if camera.is_position_behind(aim):
		return false
	if not camera.is_position_in_frustum(aim):
		return false
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, aim)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider := hit.collider as Node
	return _enemy_from(collider) == enemy


func set_current_target(enemy: Node3D) -> void:
	if current_target != null and is_instance_valid(current_target) and current_target.has_method("set_targeted"):
		current_target.set_targeted(false)
	current_target = enemy
	if current_target != null and current_target.has_method("set_targeted"):
		current_target.set_targeted(true)


func clear_target() -> void:
	set_current_target(null)


func _enemy_from(node: Node) -> Node3D:
	var current := node
	while current != null:
		if current.is_in_group("enemy"):
			return current as Node3D
		current = current.get_parent()
	return null


func _physics_process(delta: float) -> void:
	var stats := get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("is_dead") and stats.is_dead():
		velocity = Vector3.ZERO
		return
	if auto_run_on and Input.is_action_pressed("move_back"):
		auto_run_on = false
	var strafe := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var lateral := Input.get_axis("move_left", "move_right")
	if not strafe and not is_zero_approx(lateral):
		_yaw -= lateral * deg_to_rad(_turn_speed_deg_s) * delta
		rotation.y = _yaw
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if not strafe:
		input_dir.x = 0.0
	if auto_run_on:
		input_dir.y = -1.0
	var direction := global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
	velocity.x = direction.x * _move_speed_mps
	velocity.z = direction.z * _move_speed_mps
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = _jump_velocity
		else:
			velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	_refresh_visual()


func _attach_visual() -> void:
	var models := VisualModels.load_models()
	var player_entry: Dictionary = models.get("player", {})
	if str(player_entry.get("path", "")).is_empty():
		return
	var mesh := get_node_or_null("MeshInstance3D") as MeshInstance3D
	var visual := Node3D.new()
	visual.set_script(ActorVisual)
	visual.name = "ActorVisual"
	add_child(visual)
	visual.setup(player_entry, models.get("spear", {}))
	if visual.get_child_count() > 0 and mesh != null:
		mesh.visible = false


func _refresh_visual() -> void:
	var visual := get_node_or_null("ActorVisual")
	if visual == null or not visual.has_method("set_moving"):
		return
	var moving := Vector2(velocity.x, velocity.z).length() > _anim_move_threshold_mps
	visual.set_moving(moving, moving)


func _on_attacked() -> void:
	var visual := get_node_or_null("ActorVisual")
	if visual != null and visual.has_method("play_attack"):
		visual.play_attack()
