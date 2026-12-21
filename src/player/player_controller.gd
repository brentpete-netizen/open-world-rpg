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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_yaw -= motion.relative.x * _mouse_sensitivity
		rotation.y = _yaw
		var pitch := _spring_arm.rotation.x - motion.relative.y * _mouse_sensitivity
		_spring_arm.rotation.x = clampf(pitch, _pitch_min, _pitch_max)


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
