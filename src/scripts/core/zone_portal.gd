extends Area3D

const Game := preload("res://src/scripts/core/game_state_lookup.gd")

@export var target_zone_path: String = ""
@export var target_spawn_id: String = ""
@export var portal_label: String = ""

var _label: Label3D


func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	_label = get_node_or_null("Label") as Label3D
	_refresh_label()


func set_portal_label(text: String) -> void:
	portal_label = text
	_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	_label.text = portal_label
	_label.visible = not portal_label.is_empty()


func _on_body_entered(body: Node) -> void:
	if Game.is_traveling():
		return
	if body == null or not body.is_in_group("player"):
		return
	if target_zone_path.is_empty():
		push_error("ZonePortal is missing target_zone_path")
		return
	Game.travel_to(target_zone_path, target_spawn_id)
