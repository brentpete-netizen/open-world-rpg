extends Marker3D

@export var spawn_id: String = ""


func _ready() -> void:
	add_to_group("spawn_point")
	if spawn_id.is_empty():
		spawn_id = name
