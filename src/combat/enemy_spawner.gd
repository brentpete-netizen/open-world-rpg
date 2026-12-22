extends Node3D

const EnemyScript := preload("res://src/combat/enemy.gd")
const VisualModels := preload("res://src/world/visual_models.gd")
const ActorVisual := preload("res://src/world/actor_visual.gd")

var _row: Dictionary = {}
var _combat: Dictionary = {}
var _spawn: Dictionary = {}
var _color := "#cccccc"
var _enemy: CharacterBody3D
var _waiting := false
var _timer := 0.0


func setup(row: Dictionary, combat: Dictionary, spawn: Dictionary, color: String) -> void:
	_row = row
	_combat = combat
	_spawn = spawn
	_color = color
	add_to_group("enemy_spawner")
	_spawn_enemy()


func _process(delta: float) -> void:
	if not _waiting:
		return
	_timer = maxf(_timer - delta, 0.0)
	if _timer <= 0.0:
		_waiting = false
		_spawn_enemy()


func on_enemy_died() -> void:
	_enemy = null
	_waiting = true
	_timer = float(_row.get("respawn_time_s", 0))


func reset_alive() -> void:
	_waiting = false
	_timer = 0.0
	if _enemy != null and is_instance_valid(_enemy):
		_enemy.queue_free()
	_enemy = null
	_spawn_enemy()


func _spawn_enemy() -> void:
	var enemy := CharacterBody3D.new()
	enemy.set_script(EnemyScript)
	enemy.configure(_row, _combat, _spawn)
	enemy.position = Vector3.ZERO
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.6
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = mesh
	mesh_node.position = Vector3(0.0, 0.9, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(_color)
	material.roughness = 0.92
	mesh_node.material_override = material
	enemy.add_child(mesh_node)
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	shape_node.shape = shape
	shape_node.position = mesh_node.position
	enemy.add_child(shape_node)
	add_child(enemy)
	var models := VisualModels.load_models()
	var enemies: Dictionary = models.get("enemies", {})
	var enemy_id := str(_row.get("id", ""))
	if enemies.has(enemy_id):
		var visual_entry: Dictionary = enemies[enemy_id]
		if not str(visual_entry.get("path", "")).is_empty():
			mesh_node.visible = false
			var visual := Node3D.new()
			visual.set_script(ActorVisual)
			visual.name = "ActorVisual"
			enemy.add_child(visual)
			visual.setup(visual_entry)
			if visual_entry.has("move_speed_mps"):
				enemy.move_speed = float(visual_entry["move_speed_mps"])
			_place_nameplate(enemy, visual)
	_enemy = enemy


func _place_nameplate(enemy: CharacterBody3D, visual: Node3D) -> void:
	if not enemy.has_method("set_nameplate_y"):
		return
	var box := VisualModels.model_bounds(visual)
	if box.size == Vector3.ZERO:
		return
	var clearance := float(_combat.get("nameplate_clearance_m", 0.45))
	enemy.set_nameplate_y(box.position.y + box.size.y + clearance)
