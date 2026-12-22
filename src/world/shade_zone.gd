extends Area3D

var occupied := false


func _ready() -> void:
	add_to_group("shade_zone")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player") or occupied:
		return
	occupied = true
	_notify(body)


func _on_body_exited(body: Node) -> void:
	if not body.is_in_group("player") or not occupied:
		return
	occupied = false
	_notify(body)


func _notify(body: Node) -> void:
	var bar := body.get_node_or_null("SkillBar")
	if bar != null and bar.has_method("set_in_tree_shade"):
		bar.set_in_tree_shade(_any_occupied())


func _any_occupied() -> bool:
	for node in get_tree().get_nodes_in_group("shade_zone"):
		if node.occupied:
			return true
	return false
