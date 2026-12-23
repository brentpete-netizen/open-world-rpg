extends Node

const ATMOSPHERE_PATH := "res://data/atmosphere.json"

var time_hours := 9.0
var period_label := "Morning"

var _data: Dictionary = {}
var _day_length_s := 720.0
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _campfires: Array[OmniLight3D] = []
var _flicker_t := 0.0
var _zone_horizon := Color(0, 0, 0, 0)


func _ready() -> void:
	add_to_group("day_night_cycle")
	_data = _load_atmosphere()
	if _data.is_empty():
		return
	_day_length_s = float(_data["day_length_real_minutes"]) * 60.0
	time_hours = float(_data["start_time_hours"])
	_bind_scene()
	_apply_zone_overrides()
	_apply_lighting()
	_refresh_period()


func _process(delta: float) -> void:
	if _data.is_empty() or _day_length_s <= 0.0:
		return
	time_hours = fposmod(time_hours + (24.0 / _day_length_s) * delta, 24.0)
	_flicker_t += delta
	_apply_lighting()
	_refresh_period()
	_apply_campfires()


func set_time_hours(hours: float) -> void:
	time_hours = fposmod(hours, 24.0)
	_apply_lighting()
	_refresh_period()


func _apply_zone_overrides() -> void:
	var zone := get_parent()
	if zone == null:
		return
	var blockout := zone.get_node_or_null("ZoneBlockout")
	if blockout == null:
		return
	var path := str(blockout.get("zone_path"))
	if path.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var atmosphere: Dictionary = (parsed as Dictionary).get("atmosphere", {})
	if atmosphere.is_empty() or _environment == null:
		return
	if atmosphere.has("fog_enabled"):
		_environment.fog_enabled = bool(atmosphere["fog_enabled"])
	if str(atmosphere.get("fog_mode", "")) == "depth":
		_environment.fog_mode = Environment.FOG_MODE_DEPTH
		_environment.fog_depth_begin = float(atmosphere.get("fog_depth_begin_m", 0.0))
		_environment.fog_depth_end = float(atmosphere.get("fog_depth_end_m", 0.0))
	if atmosphere.has("fog_density"):
		_environment.fog_density = float(atmosphere["fog_density"])
	if atmosphere.has("horizon_color"):
		_zone_horizon = _color(atmosphere["horizon_color"])
		_zone_horizon.a = 1.0
		_environment.fog_light_color = _zone_horizon
		if _sky_material != null:
			_sky_material.sky_horizon_color = _zone_horizon
			_sky_material.ground_horizon_color = _zone_horizon


func _load_atmosphere() -> Dictionary:
	var file := FileAccess.open(ATMOSPHERE_PATH, FileAccess.READ)
	if file == null:
		push_error("Missing atmosphere data at %s" % ATMOSPHERE_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Atmosphere data must be a JSON object")
		return {}
	return parsed


func _bind_scene() -> void:
	var zone := get_parent()
	var world := zone.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null:
		_environment = world.environment
		if _environment != null and _environment.sky != null:
			_sky_material = _environment.sky.sky_material as ProceduralSkyMaterial
	_sun = zone.get_node_or_null("Sun") as DirectionalLight3D
	if _sun != null:
		_sun.shadow_enabled = bool(_data.get("shadow_enabled", true))
		_sun.shadow_blur = float(_data.get("shadow_blur", 1.0))
	if _environment != null:
		_environment.fog_enabled = bool(_data.get("fog_enabled", true))
		_environment.fog_density = float(_data["fog_density"])
		_environment.fog_aerial_perspective = float(_data["fog_aerial_perspective"])
		_environment.fog_sky_affect = float(_data["fog_sky_affect"])
		_environment.tonemap_exposure = float(_data["tonemap_exposure"])
	_collect_campfires()


func _collect_campfires() -> void:
	_campfires.clear()
	for node in get_tree().get_nodes_in_group("campfire_light"):
		if node is OmniLight3D:
			_campfires.append(node as OmniLight3D)


func _apply_lighting() -> void:
	var sample := _sample_keyframes(time_hours)
	if _sun != null:
		_sun.rotation_degrees = Vector3(
			float(sample["sun_pitch_deg"]), float(_data["sun_yaw_deg"]), 0.0
		)
		_sun.light_color = _color(sample["light_color"])
		_sun.light_energy = float(sample["light_energy"])
	if _environment != null:
		_environment.ambient_light_energy = float(sample["ambient_energy"])
		var horizon := _horizon_color(sample)
		_environment.fog_light_color = horizon
	if _sky_material != null:
		_sky_material.sky_top_color = _color(sample["sky_top"])
		_sky_material.sky_horizon_color = _horizon_color(sample)
		_sky_material.ground_bottom_color = _color(sample["ground_bottom"])
		_sky_material.ground_horizon_color = _horizon_color(sample)


func _apply_campfires() -> void:
	if _campfires.is_empty():
		_collect_campfires()
	var camp: Dictionary = _data.get("campfire", {})
	if camp.is_empty():
		return
	var energy := float(camp["day_energy"])
	if _campfire_boosted():
		energy = float(camp["night_energy"])
	var flicker := 1.0 + sin(_flicker_t * float(camp["flicker_speed"])) * float(camp["flicker_amount"])
	flicker += sin(_flicker_t * float(camp["flicker_speed"]) * 1.7) * float(camp["flicker_amount"]) * 0.45
	var color := _color(camp["color"])
	for light in _campfires:
		if not is_instance_valid(light):
			continue
		light.light_color = color
		light.omni_range = float(camp["range_m"])
		light.light_energy = energy * flicker


func _campfire_boosted() -> bool:
	var camp: Dictionary = _data.get("campfire", {})
	var start := float(camp.get("boost_start_hours", 16.5))
	var finish := float(camp.get("boost_end_hours", 5.5))
	if start <= finish:
		return time_hours >= start and time_hours < finish
	return time_hours >= start or time_hours < finish


func _refresh_period() -> void:
	period_label = "Morning"
	for entry in _data.get("periods", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if _hour_in_period(time_hours, float(entry["start_hours"]), float(entry["end_hours"])):
			period_label = str(entry.get("label", period_label))
			return


func _hour_in_period(hour: float, start: float, finish: float) -> bool:
	if start <= finish:
		return hour >= start and hour < finish
	return hour >= start or hour < finish


func _sample_keyframes(hour: float) -> Dictionary:
	var frames: Array = _data.get("keyframes", [])
	if frames.is_empty():
		return {}
	var previous: Dictionary = frames[frames.size() - 1]
	var next: Dictionary = frames[0]
	var previous_time := float(previous["time_hours"])
	var next_time := float(next["time_hours"])
	for i in frames.size():
		var frame: Dictionary = frames[i]
		var frame_time := float(frame["time_hours"])
		if frame_time <= hour:
			previous = frame
			previous_time = frame_time
			var wrap_index := (i + 1) % frames.size()
			next = frames[wrap_index]
			next_time = float(next["time_hours"])
	var span := next_time - previous_time
	if span <= 0.0:
		span += 24.0
	var elapsed := hour - previous_time
	if elapsed < 0.0:
		elapsed += 24.0
	var weight := clampf(elapsed / span, 0.0, 1.0)
	return {
		"sun_pitch_deg": lerpf(float(previous["sun_pitch_deg"]), float(next["sun_pitch_deg"]), weight),
		"light_color": _lerp_rgb(previous["light_color"], next["light_color"], weight),
		"light_energy": lerpf(float(previous["light_energy"]), float(next["light_energy"]), weight),
		"ambient_energy": lerpf(float(previous["ambient_energy"]), float(next["ambient_energy"]), weight),
		"sky_top": _lerp_rgb(previous["sky_top"], next["sky_top"], weight),
		"sky_horizon": _lerp_rgb(previous["sky_horizon"], next["sky_horizon"], weight),
		"ground_bottom": _lerp_rgb(previous["ground_bottom"], next["ground_bottom"], weight),
		"ground_horizon": _lerp_rgb(previous["ground_horizon"], next["ground_horizon"], weight),
	}


func _lerp_rgb(from_value: Variant, to_value: Variant, weight: float) -> Array:
	var a: Array = from_value
	var b: Array = to_value
	return [
		lerpf(float(a[0]), float(b[0]), weight),
		lerpf(float(a[1]), float(b[1]), weight),
		lerpf(float(a[2]), float(b[2]), weight),
	]


func _horizon_color(sample: Dictionary) -> Color:
	if _zone_horizon.a > 0.0:
		return _zone_horizon
	return _color(sample["sky_horizon"])


func _color(values: Variant) -> Color:
	var rgb: Array = values
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
