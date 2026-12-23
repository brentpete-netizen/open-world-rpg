extends Node

signal stats_changed
signal inventory_changed
signal leveled_up
signal toast(text: String)
signal died
signal respawned

const PLAYER_DATA_PATH := "res://data/player.json"
const ITEMS_PATH := "res://data/items.json"
const LOOT_PATH := "res://data/loot.json"
const COMBAT_PATH := "res://data/combat.json"
const Audio := preload("res://src/scripts/core/audio_lookup.gd")

var level := 1
var xp := 0
var copper := 0
var max_hp := 0.0
var hp := 0.0
var bonus_damage := 0.0
var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0

var _player_data: Dictionary = {}
var _items: Dictionary = {}
var _loot: Dictionary = {}
var _combat: Dictionary = {}
var _bag: Dictionary = {}
var _equipped: Dictionary = {}
var _base_max_hp := 0.0
var _dead := false
var _death_left := 0.0


func _ready() -> void:
	_player_data = _load_object(PLAYER_DATA_PATH)
	_loot = _load_object(LOOT_PATH)
	_combat = _load_object(COMBAT_PATH)
	_load_items()
	level = int(_player_data.get("start_level", 1))
	xp = 0
	copper = int(_player_data.get("start_copper", 0))
	bonus_damage = float(_player_data.get("start_bonus_damage", 0))
	_base_max_hp = float(_player_data.get("start_max_hp", 0))
	var start_equipped: Dictionary = _player_data.get("start_equipped", {})
	for slot in start_equipped.keys():
		_equipped[str(slot)] = str(start_equipped[slot])
	for item_id in _player_data.get("start_bag", []):
		add_item(str(item_id), 1, false)
	_recalc_max_hp()
	hp = max_hp
	stats_changed.emit()
	inventory_changed.emit()


func remember_spawn(at: Vector3, yaw: float) -> void:
	spawn_position = at
	spawn_yaw = yaw


func is_dead() -> bool:
	return _dead


func _process(delta: float) -> void:
	if _dead:
		_death_left = maxf(_death_left - delta, 0.0)
		if _death_left <= 0.0:
			_finish_respawn()
		return
	_tick_regen(delta)


func hp_regen_per_s() -> float:
	var table: Array = _player_data.get("hp_regen_per_s", [])
	var index := level - int(_player_data.get("start_level", 1))
	if index < 0 or index >= table.size():
		return 0.0
	return float(table[index])


func _tick_regen(delta: float) -> void:
	if hp >= max_hp:
		return
	var rate := hp_regen_per_s()
	if rate <= 0.0:
		return
	heal(rate * delta)


func item_def(item_id: String) -> Dictionary:
	return _items.get(item_id, {})


func vendor_stock_ids(vendor_id: String = "wagon_vendor") -> Array[String]:
	var ids: Array[String] = []
	for item_id in _items.keys():
		var item: Dictionary = _items[item_id]
		if not bool(item.get("vendor_stock", false)):
			continue
		var listed: Array = item.get("vendor_ids", [])
		if listed.is_empty():
			if vendor_id == "wagon_vendor":
				ids.append(str(item_id))
			continue
		if vendor_id in listed:
			ids.append(str(item_id))
	ids.sort()
	return ids


func item_count(item_id: String) -> int:
	return int(_bag.get(item_id, 0))


func bag_ids() -> Array[String]:
	var ids: Array[String] = []
	for item_id in _bag.keys():
		if int(_bag[item_id]) > 0:
			ids.append(str(item_id))
	ids.sort()
	return ids


func equipped_id(slot: String) -> String:
	return str(_equipped.get(slot, ""))


func weapon_damage_bonus() -> int:
	var item := item_def(equipped_id("main_hand"))
	return int(item.get("damage_bonus", 0))


func attack_damage(skill_damage: float) -> float:
	return skill_damage + float(bonus_damage) + float(weapon_damage_bonus())


func add_item(item_id: String, count: int = 1, notify: bool = true) -> void:
	if item_id.is_empty() or count <= 0:
		return
	_bag[item_id] = item_count(item_id) + count
	if notify:
		inventory_changed.emit()
		stats_changed.emit()


func remove_item(item_id: String, count: int = 1) -> bool:
	if item_count(item_id) < count:
		return false
	var left := item_count(item_id) - count
	if left <= 0:
		_bag.erase(item_id)
	else:
		_bag[item_id] = left
	inventory_changed.emit()
	stats_changed.emit()
	return true


func equip_from_bag(item_id: String) -> bool:
	var item := item_def(item_id)
	var slot := str(item.get("slot", ""))
	if slot.is_empty() or item_count(item_id) <= 0:
		return false
	if not remove_item(item_id, 1):
		return false
	var previous := equipped_id(slot)
	_equipped[slot] = item_id
	if not previous.is_empty():
		add_item(previous, 1, false)
	_recalc_max_hp()
	hp = minf(hp, max_hp)
	inventory_changed.emit()
	stats_changed.emit()
	return true


func add_copper(amount: int) -> void:
	copper += amount
	stats_changed.emit()


func spend_copper(amount: int) -> bool:
	if copper < amount:
		return false
	copper -= amount
	stats_changed.emit()
	return true


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	_try_level_up()
	stats_changed.emit()


func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	hp = minf(hp + amount, max_hp)
	stats_changed.emit()


func take_damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	hp = maxf(hp - amount, 0.0)
	stats_changed.emit()
	if hp <= 0.0:
		Audio.play_sfx("player_death")
		_begin_death()
	else:
		Audio.play_sfx("player_hurt")


func use_health_potion() -> bool:
	return use_consumable("health_potion")


func use_consumable(item_id: String) -> bool:
	var item := item_def(item_id)
	if item.is_empty() or str(item.get("type", "")) != "consumable":
		return false
	if item_count(item_id) <= 0:
		return false
	if not remove_item(item_id, 1):
		return false
	heal(float(item.get("heal_amount", 0)))
	return true


func restore_full_hp() -> void:
	if _dead:
		return
	hp = max_hp
	stats_changed.emit()


func award_kill(enemy_id: String, xp_reward: int) -> void:
	add_xp(xp_reward)
	var copper_min := int(_combat.get("kill_copper_min", 0))
	var copper_max := int(_combat.get("kill_copper_max", copper_min))
	var gained := copper_min
	if copper_max > copper_min:
		gained = randi_range(copper_min, copper_max)
	add_copper(gained)
	var loot_id := str(_loot.get(enemy_id, ""))
	var parts: PackedStringArray = ["+%s XP" % xp_reward, "+%s copper" % gained]
	if not loot_id.is_empty():
		add_item(loot_id, 1)
		Audio.play_sfx("loot_pickup")
		var loot_item := item_def(loot_id)
		parts.append(str(loot_item.get("name", loot_id)))
	toast.emit(", ".join(parts))


func xp_to_next() -> int:
	var table: Array = _player_data.get("xp_to_next_level", [])
	var index := level - int(_player_data.get("start_level", 1))
	if index < 0 or index >= table.size():
		return 0
	return int(table[index])


func level_up_notice_s() -> float:
	return float(_player_data.get("level_up_notice_s", 0))


func loot_toast_s() -> float:
	return float(_player_data.get("loot_toast_s", 0))


func interact_range_m() -> float:
	return float(_player_data.get("interact_range_m", 0))


func death_overlay_s() -> float:
	return float(_player_data.get("death_overlay_s", 0))


func export_inventory() -> Dictionary:
	return _bag.duplicate()


func export_equipped() -> Dictionary:
	return _equipped.duplicate()


func apply_save(data: Dictionary) -> void:
	level = int(data.get("level", level))
	xp = int(data.get("xp", xp))
	copper = int(data.get("copper", copper))
	_apply_level_stats()
	_bag.clear()
	var inventory: Dictionary = data.get("inventory", {})
	for item_id in inventory.keys():
		var count := int(inventory[item_id])
		if count > 0:
			_bag[str(item_id)] = count
	_equipped.clear()
	var equipped: Dictionary = data.get("equipped_items", {})
	for slot in equipped.keys():
		_equipped[str(slot)] = str(equipped[slot])
	_recalc_max_hp()
	hp = clampf(float(data.get("hp", max_hp)), 0.0, max_hp)
	_dead = false
	_death_left = 0.0
	stats_changed.emit()
	inventory_changed.emit()


func _try_level_up() -> void:
	var cap := int(_player_data.get("level_cap", level))
	while level < cap:
		var need := xp_to_next()
		if need <= 0 or xp < need:
			break
		xp -= need
		level += 1
		var gain := _level_gain(level)
		_base_max_hp += float(gain.get("max_hp", 0))
		bonus_damage += float(gain.get("damage", 0))
		_recalc_max_hp()
		hp = max_hp
		leveled_up.emit()
		Audio.play_sfx("level_up")
		toast.emit("LEVEL UP!")


func _apply_level_stats() -> void:
	_base_max_hp = float(_player_data.get("start_max_hp", 0))
	bonus_damage = float(_player_data.get("start_bonus_damage", 0))
	var start_level := int(_player_data.get("start_level", 1))
	for reached in range(start_level + 1, level + 1):
		var gain := _level_gain(reached)
		_base_max_hp += float(gain.get("max_hp", 0))
		bonus_damage += float(gain.get("damage", 0))


func _level_gain(reached_level: int) -> Dictionary:
	for band in _player_data.get("level_up_bands", []):
		if typeof(band) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = band
		if reached_level >= int(entry.get("min_level", 0)) and reached_level <= int(entry.get("max_level", 0)):
			return entry
	return {}


func _recalc_max_hp() -> void:
	var bonus := 0
	for slot in _equipped.keys():
		var item := item_def(str(_equipped[slot]))
		bonus += int(item.get("max_hp_bonus", 0))
	max_hp = _base_max_hp + float(bonus)


func _begin_death() -> void:
	_dead = true
	_death_left = death_overlay_s()
	died.emit()
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_method("drop_aggro"):
			enemy.drop_aggro()
	var body := get_parent() as CharacterBody3D
	if body != null:
		body.velocity = Vector3.ZERO


func _finish_respawn() -> void:
	var body := get_parent() as Node3D
	if body != null:
		body.global_position = spawn_position
		body.rotation.y = spawn_yaw
		if body is CharacterBody3D:
			(body as CharacterBody3D).velocity = Vector3.ZERO
	hp = max_hp
	_dead = false
	_death_left = 0.0
	respawned.emit()
	stats_changed.emit()


func _load_items() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Items data must be an array")
		return
	for entry in parsed:
		if typeof(entry) == TYPE_DICTIONARY:
			_items[str(entry.get("id", ""))] = entry


func _load_object(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Expected a JSON object at %s" % path)
		return {}
	return parsed
