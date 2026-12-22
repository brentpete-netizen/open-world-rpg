extends CharacterBody3D

const PLAYER_DATA_PATH := "res://data/player.json"

@onready var _spring_arm: SpringArm3D = $SpringArm3D

var _move_speed_mps := 0.0
var _jump_velocity := 0.0
var _gravity := 0.0
var _mouse_sensitivity := 0.0
var _pitch_min := 0.0
var _pitch_max := 0.0
var _yaw := 0.0
var _orbiting := false
var _saved_mouse_position := Vector2.ZERO
var current_target: Node3D = null


func _ready() -> void:
	var data := _load_player_data()
	_move_speed_mps = float(data["move_speed_mps"])
	_jump_velocity = float(data["jump_velocity"])
	_gravity = float(data["gravity"])
	_mouse_sensitivity = float(data["mouse_sensitivity"])
	_pitch_min = deg_to_rad(float(data["pitch_min_deg"]))
	_pitch_max = deg_to_rad(float(data["pitch_max_deg"]))
	_spring_arm.spring_length = float(data["camera_distance_m"])
	_spring_arm.position.y = float(data["camera_height_m"])
	_spring_arm.rotation.x = deg_to_rad(float(data["camera_pitch_deg"]))
	_yaw = rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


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


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_RIGHT:
			return
		if button.pressed:
			_saved_mouse_position = button.position
			_orbiting = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_orbiting = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Input.warp_mouse(_saved_mouse_position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _orbiting:
		var motion := event as InputEventMouseMotion
		_yaw -= motion.relative.x * _mouse_sensitivity
		rotation.y = _yaw
		var pitch := _spring_arm.rotation.x - motion.relative.y * _mouse_sensitivity
		_spring_arm.rotation.x = clampf(pitch, _pitch_min, _pitch_max)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT and not _orbiting:
			_select_enemy_under_cursor(button.position)
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _orbiting:
			_orbiting = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Input.warp_mouse(_saved_mouse_position)


func _select_enemy_under_cursor(mouse_position: Vector2) -> void:
	var camera := $SpringArm3D/Camera3D as Camera3D
	var origin := camera.project_ray_origin(mouse_position)
	var normal := camera.project_ray_normal(mouse_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + normal * camera.far)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.collider as Node
	if collider != null and collider.is_in_group("enemy"):
		current_target = collider as Node3D


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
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
