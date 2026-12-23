extends CharacterBody3D

enum State { IDLE, PATROL, CHASE, ATTACK, LEASH }

const ENEMIES_PATH := "res://data/enemies.csv"
const COMBAT_PATH := "res://data/combat.json"
const Audio := preload("res://src/scripts/core/audio_lookup.gd")

var enemy_id := ""
var display_name := ""
var max_hp := 0.0
var hp := 0.0
var damage_amount := 0.0
var xp_reward := 0
var respawn_time_s := 0.0
var attack_speed := 1.0
var aggro_radius := 0.0
var leash_radius := 0.0
var behavior := ""
var attack_range := 0.0
var move_speed := 0.0
var gravity_accel := 0.0
var anim_move_threshold_mps := 0.0
var home := Vector3.ZERO
var patrol_points: Array[Vector3] = []
var wander_radius := 0.0
var pause_s := 0.0
var pause_index := -1
var face_yaw_deg := 0.0
var _state := State.IDLE
var _patrol_index := 0
var _wait := 0.0
var _attack_timer := 0.0
var _flash := ""
var _wander_target := Vector3.ZERO
var _label: Label3D
var _marker: MeshInstance3D
var _combat: Dictionary = {}
var _provoked := false
var _stay_min := Vector2.ZERO
var _stay_max := Vector2.ZERO
var _has_stay := false
var _stuck_time_s := 0.0
var _stuck_progress_m := 0.0
var _stuck_elapsed := 0.0
var _stuck_origin := Vector3.ZERO
var _move_goal := Vector3.ZERO
var _root_left := 0.0
var _last_skill_id := ""


func configure(row: Dictionary, combat: Dictionary, spawn: Dictionary) -> void:
	enemy_id = str(row["id"])
	display_name = str(row["name"])
	max_hp = float(row["hp"])
	hp = max_hp
	damage_amount = float(row["damage"])
	xp_reward = int(row["xp_reward"])
	respawn_time_s = float(row["respawn_time_s"])
	attack_speed = float(row["attack_speed"])
	aggro_radius = float(row["aggro_radius"])
	leash_radius = float(row["leash_radius"])
	behavior = str(row["behavior"])
	attack_range = float(combat["enemy_attack_range_m"])
	move_speed = float(combat["enemy_move_speed_mps"])
	gravity_accel = float(combat["enemy_gravity"])
	anim_move_threshold_mps = float(combat["anim_move_threshold_mps"])
	_combat = combat
	wander_radius = float(spawn.get("wander_radius", 0.0))
	pause_s = float(spawn.get("pause_s", 0.0))
	pause_index = int(spawn.get("pause_index", -1))
	face_yaw_deg = float(spawn.get("face_yaw_deg", 0.0))
	for point in spawn.get("patrol", []):
		patrol_points.append(_vector3(point))
	_stuck_time_s = float(combat["stuck_time_s"])
	_stuck_progress_m = float(combat["stuck_progress_m"])
	if spawn.has("stay_min") and spawn.has("stay_max"):
		var stay_min: Array = spawn["stay_min"]
		var stay_max: Array = spawn["stay_max"]
		_stay_min = Vector2(float(stay_min[0]), float(stay_min[1]))
		_stay_max = Vector2(float(stay_max[0]), float(stay_max[1]))
		_has_stay = true


static func load_rows() -> Dictionary:
	var text := FileAccess.get_file_as_string(ENEMIES_PATH)
	var lines := text.replace("\r", "").split("\n", false)
	var header := lines[0].split(",")
	var rows := {}
	for line_index in range(1, lines.size()):
		var line := lines[line_index].strip_edges()
		if line.is_empty():
			continue
		var cols := line.split(",")
		var row := {}
		for column in header.size():
			row[header[column]] = cols[column]
		rows[str(row["id"])] = row
	return rows


static func load_combat() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMBAT_PATH))
	return parsed


func _ready() -> void:
	add_to_group("enemy")
	home = global_position
	_wander_target = home
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, float(_combat["nameplate_y_m"]), 0)
	_label.font_size = 48
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.no_depth_test = true
	add_child(_label)
	_stuck_origin = global_position
	_add_pick_body()
	_add_marker()
	_refresh_label()


func _physics_process(delta: float) -> void:
	if _root_left > 0.0:
		_root_left = maxf(_root_left - delta, 0.0)
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravity_accel * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		_refresh_label()
		_refresh_visual()
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if _state != State.LEASH and _should_leash():
		_begin_leash()
	match _state:
		State.IDLE:
			_tick_idle(delta, player)
		State.PATROL:
			_tick_patrol(delta, player)
		State.CHASE:
			_tick_chase(player)
		State.ATTACK:
			_tick_attack(delta, player)
		State.LEASH:
			_tick_leash()
	if not is_on_floor():
		velocity.y -= gravity_accel * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	_recover_if_stuck(delta)
	_refresh_label()
	_refresh_visual()


func _should_leash() -> bool:
	if global_position.distance_to(home) > leash_radius:
		return true
	return _inside_safe_zone()


func _inside_safe_zone() -> bool:
	for node in get_tree().get_nodes_in_group("safe_zone"):
		if node.has_meta("half_extents"):
			var half: Vector3 = node.get_meta("half_extents")
			var offset := global_position - (node as Node3D).global_position
			if absf(offset.x) <= half.x and absf(offset.z) <= half.z:
				return true
			continue
		var radius := float(node.get_meta("radius", 0.0))
		if global_position.distance_to((node as Node3D).global_position) <= radius:
			return true
	return false


func _begin_leash() -> void:
	_state = State.LEASH
	_provoked = false
	hp = max_hp
	_flash = ""
	_wait = 0.0


func _tick_idle(delta: float, player: Node3D) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _player_distance(player) <= aggro_radius:
		_begin_chase()
		return
	if behavior == "guard_den":
		return
	_wait -= delta
	if _wait <= 0.0:
		_state = State.PATROL


func _tick_patrol(delta: float, player: Node3D) -> void:
	if _player_distance(player) <= aggro_radius:
		_begin_chase()
		return
	if _wait > 0.0:
		_wait -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		if behavior == "patrol_pause_overlook":
			rotation.y = deg_to_rad(face_yaw_deg)
		return
	var destination := _next_patrol_point()
	if _move_toward(destination):
		_advance_patrol()


func _tick_chase(player: Node3D) -> void:
	if player == null:
		_state = State.PATROL
		return
	var distance := _player_distance(player)
	if distance <= attack_range:
		_state = State.ATTACK
		_attack_timer = 0.0
		return
	if distance > aggro_radius and not _provoked:
		_state = State.PATROL
		return
	_move_toward(_stay_point(player.global_position))


func _tick_attack(delta: float, player: Node3D) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if player == null or _player_distance(player) > attack_range:
		_state = State.CHASE
		return
	_look_at_flat(player.global_position)
	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = attack_speed
		_flash = "%s" % damage_amount
		_hit_player(player)
		_play_attack_visual()


func drop_aggro() -> void:
	_provoked = false
	if _state == State.CHASE or _state == State.ATTACK:
		_begin_leash()


func provoke() -> void:
	if hp <= 0.0 or _state == State.LEASH:
		return
	_provoked = true
	if _state != State.ATTACK:
		_begin_chase()


func take_damage(amount: float, skill_id: String = "") -> void:
	if hp <= 0.0 or amount <= 0.0:
		return
	if not skill_id.is_empty():
		_last_skill_id = skill_id
	hp = maxf(hp - amount, 0.0)
	_flash = "-%s" % amount
	if hp <= 0.0:
		_die()
		return
	Audio.play_sfx("enemy_hit")
	provoke()


func apply_root(duration_s: float) -> void:
	_root_left = maxf(_root_left, duration_s)
	velocity.x = 0.0
	velocity.z = 0.0


func _hit_player(player: Node3D) -> void:
	if player == null:
		return
	var stats := player.get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("take_damage"):
		stats.take_damage(damage_amount)


func _begin_chase() -> void:
	if _state != State.CHASE and _state != State.ATTACK:
		Audio.play_sfx("enemy_aggro")
	_state = State.CHASE


func _die() -> void:
	Audio.play_sfx("enemy_death")
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var stats := player.get_node_or_null("PlayerStats")
		if stats != null and stats.has_method("award_kill"):
			stats.award_kill(enemy_id, xp_reward)
		var quests := player.get_node_or_null("QuestLog")
		if quests != null and quests.has_method("note_kill"):
			quests.note_kill(enemy_id, _last_skill_id)
		if player.has_method("clear_target") and player.get("current_target") == self:
			player.clear_target()
		elif player.get("current_target") == self:
			player.current_target = null
	var spawner := get_parent()
	queue_free()
	if spawner != null and spawner.has_method("on_enemy_died"):
		spawner.on_enemy_died()


func _tick_leash() -> void:
	_flash = ""
	if _move_toward(_stay_point(home)):
		hp = max_hp
		_state = State.IDLE
		_wait = 0.4
		_patrol_index = 0


func _next_patrol_point() -> Vector3:
	if behavior == "patrol_short" or behavior == "patrol_pack" or patrol_points.is_empty():
		if _wander_target.distance_to(global_position) < 1.2:
			_pick_wander_target()
		return _wander_target
	return patrol_points[_patrol_index]


func _advance_patrol() -> void:
	if behavior == "patrol_pause_overlook" and _patrol_index == pause_index:
		_wait = pause_s
	if patrol_points.is_empty():
		_pick_wander_target()
		return
	_patrol_index = (_patrol_index + 1) % patrol_points.size()


func _pick_wander_target() -> void:
	var angle := randf() * TAU
	var reach := randf_range(1.0, maxf(wander_radius, 1.0))
	_wander_target = home + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)


func _stay_point(target: Vector3) -> Vector3:
	if not _has_stay:
		return target
	return Vector3(
		clampf(target.x, _stay_min.x, _stay_max.x),
		target.y,
		clampf(target.z, _stay_min.y, _stay_max.y)
	)


func _move_toward(target: Vector3) -> bool:
	target = _stay_point(target)
	var flat := Vector3(target.x, global_position.y, target.z)
	_move_goal = flat
	var offset := flat - global_position
	if offset.length() <= 1.1:
		velocity.x = 0.0
		velocity.z = 0.0
		_stuck_elapsed = 0.0
		return true
	var direction := offset.normalized()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	_look_at_flat(flat)
	return false


func _recover_if_stuck(delta: float) -> void:
	if _state != State.PATROL and _state != State.CHASE and _state != State.LEASH:
		_stuck_elapsed = 0.0
		return
	if velocity.x == 0.0 and velocity.z == 0.0:
		_stuck_elapsed = 0.0
		_stuck_origin = global_position
		return
	_stuck_elapsed += delta
	if _stuck_elapsed < _stuck_time_s:
		return
	var moved := Vector2(global_position.x - _stuck_origin.x, global_position.z - _stuck_origin.z).length()
	_stuck_elapsed = 0.0
	_stuck_origin = global_position
	if moved >= _stuck_progress_m:
		return
	if _state == State.PATROL:
		_advance_patrol()
		return
	var side := Vector3(-velocity.z, 0.0, velocity.x).normalized()
	global_position += side * _stuck_progress_m


func _look_at_flat(target: Vector3) -> void:
	var flat := Vector3(target.x, global_position.y, target.z)
	if flat.distance_squared_to(global_position) < 0.01:
		return
	look_at(flat, Vector3.UP)


func _player_distance(player: Node3D) -> float:
	if player == null:
		return 9999.0
	return global_position.distance_to(player.global_position)


func _refresh_label() -> void:
	var state_name := "Idle"
	match _state:
		State.PATROL:
			state_name = "Patrol"
		State.CHASE:
			state_name = "Chase"
		State.ATTACK:
			state_name = "Attack"
		State.LEASH:
			state_name = "Leash"
	if _root_left > 0.0:
		state_name = "Rooted"
	var line := "%s\n%s  %s/%s" % [display_name, state_name, hp, max_hp]
	if not _flash.is_empty() and _state == State.ATTACK:
		line += "\n%s" % _flash
	_label.text = line


func _refresh_visual() -> void:
	var visual := get_node_or_null("ActorVisual")
	if visual == null or not visual.has_method("set_moving"):
		return
	var moving := Vector2(velocity.x, velocity.z).length() > anim_move_threshold_mps
	var running := _state == State.CHASE or _state == State.LEASH
	visual.set_moving(moving, running)


func _play_attack_visual() -> void:
	var visual := get_node_or_null("ActorVisual")
	if visual != null and visual.has_method("play_attack"):
		visual.play_attack()


func set_targeted(active: bool) -> void:
	if _marker != null:
		_marker.visible = active


func set_nameplate_y(height: float) -> void:
	if _label != null:
		_label.position.y = height


func _add_pick_body() -> void:
	var area := Area3D.new()
	area.name = "TargetPick"
	area.collision_layer = 1
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = float(_combat["target_pick_radius_m"])
	shape.height = float(_combat["target_pick_height_m"])
	shape_node.shape = shape
	shape_node.position = Vector3(0.0, shape.height * 0.5, 0.0)
	area.add_child(shape_node)
	add_child(area)


func _add_marker() -> void:
	_marker = MeshInstance3D.new()
	_marker.name = "TargetMarker"
	var mesh := TorusMesh.new()
	mesh.outer_radius = float(_combat["target_marker_radius_m"])
	mesh.inner_radius = float(_combat["target_marker_inner_radius_m"])
	_marker.mesh = mesh
	_marker.position = Vector3(0.0, float(_combat["target_marker_y_m"]), 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(str(_combat["target_marker_color"]))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.7
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = material
	_marker.visible = false
	add_child(_marker)


func _vector3(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))
