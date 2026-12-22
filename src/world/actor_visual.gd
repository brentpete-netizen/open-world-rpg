extends Node3D

const VisualModels := preload("res://src/world/visual_models.gd")

var _player: AnimationPlayer
var _clips: Dictionary = {}
var _attack_left := 0.0
var _moving := false
var _running := false


func setup(entry: Dictionary, spear: Dictionary = {}) -> void:
	_clips = entry
	var model := VisualModels.instantiate_path(str(entry.get("path", "")))
	if model == null:
		return
	VisualModels.apply_transform(model, entry)
	add_child(model)
	_player = VisualModels.ensure_animation_player(model)
	var libraries: Array = entry.get("animation_libraries", [])
	if not libraries.is_empty():
		VisualModels.merge_animation_libraries(_player, libraries)
	if not spear.is_empty():
		VisualModels.attach_greybox_spear(model, spear)
	_play_idle()


func set_moving(moving: bool, running: bool = false) -> void:
	_moving = moving
	_running = running


func play_attack() -> void:
	var clip := str(_clips.get("attack", ""))
	if clip.is_empty() or _player == null:
		return
	VisualModels.play_clip(_player, clip, true)
	_attack_left = float(VisualModels.load_models().get("attack_fallback_s", 0.0))
	var resolved := VisualModels.resolve_animation(_player, clip)
	if not resolved.is_empty() and _player.has_animation(resolved):
		_attack_left = _player.get_animation(resolved).length


func _process(delta: float) -> void:
	if _attack_left > 0.0:
		_attack_left = maxf(_attack_left - delta, 0.0)
		return
	if _moving:
		var clip_key := str(_clips.get("move_clip", "walk"))
		if _running:
			clip_key = "run"
		var clip := str(_clips.get(clip_key, _clips.get("walk", "")))
		if clip.is_empty():
			clip = str(_clips.get("walk", ""))
		VisualModels.play_clip(_player, clip)
		return
	_play_idle()


func _play_idle() -> void:
	VisualModels.play_clip(_player, str(_clips.get("idle", "")))
