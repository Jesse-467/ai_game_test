@tool
extends Node3D
## HD-2D cinematic lighting, ACES tonemap, climate fog, soft sun/moon shadows,
## and pooled dynamic flickering OmniLight3D lanterns/braziers.

const District = preload("res://world/district.gd")
const Space3D = preload("res://world/view3d/space3d.gd")

const MAX_POOL_LIGHTS := 10

var _env_node: WorldEnvironment
var _sun: DirectionalLight3D
var _pool: Array[OmniLight3D] = []
var _light_points: Array[Vector3] = []
var _climate := "winter"
var _lighting := ""
var _pool_anchor := Vector3.INF
var _lit := 0


func set_weather(mode: String) -> void:
	_climate = mode


func configure(district: District, mode: String) -> void:
	_climate = mode
	_pool_anchor = Vector3.INF
	if not _env_node:
		_env_node = WorldEnvironment.new()
		_env_node.name = "WorldEnv"
		add_child(_env_node)
	if not _sun:
		_sun = DirectionalLight3D.new()
		_sun.name = "SunLight"
		_sun.shadow_enabled = true
		_sun.shadow_bias = 0.04
		_sun.shadow_normal_bias = 1.2
		_sun.directional_shadow_max_distance = 55.0
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		add_child(_sun)
	if _pool.is_empty():
		for i in MAX_POOL_LIGHTS:
			var lamp := OmniLight3D.new()
			lamp.name = "WarmLamp_%d" % i
			lamp.light_color = Color("ff9b42")
			lamp.omni_range = 5.0
			lamp.omni_attenuation = 1.4
			lamp.shadow_enabled = false
			lamp.visible = false
			add_child(lamp)
			_pool.append(lamp)

	_apply_climate(_climate)
	_light_points.clear()
	for pt: Vector2 in district.lights:
		_light_points.append(Space3D.to_3d(pt, Space3D.ground_y(district, pt) + 1.55))
	# 檐下灯盏与宫门立柱随建筑一起移动。模型和光源均以同一个门槛为准。
	for item in district.objects:
		if item.door.is_zero_approx() or item.sheet not in ["iso_halls", "iso_halls_winter"]:
			continue
		var center := Space3D.to_3d(item.door, Space3D.ground_y(district, item.door) + 2.08)
		for side: float in [-1.0, 1.0]:
			_light_points.append(center + Vector3.RIGHT * side * 1.47)


func update_lights(hero_logical: Vector2, time: float, night_alert: bool = false) -> void:
	var mode := "night" if night_alert else _climate
	if mode != _lighting:
		_apply_climate(mode)
	var hero3 := Space3D.to_3d(hero_logical)
	if _pool_anchor.distance_squared_to(hero3) >= 0.25:
		_rank_lamps(hero3)
	var energy_base := 1.09 if mode in ["winter", "night", "vault", "curfew", "moon", "storm", "siege"] else 0.34
	for i in _lit:
		var lamp := _pool[i]
		var p := lamp.position
		lamp.light_energy = energy_base + sin(time * 5.2 + p.x * 1.7 + p.z) * 0.085


func _rank_lamps(anchor: Vector3) -> void:
	_pool_anchor = anchor
	var nearby: Array[Vector3] = []
	for point in _light_points:
		if point.distance_squared_to(anchor) < 26.0 * 26.0:
			nearby.append(point)
	nearby.sort_custom(func(a: Vector3, b: Vector3):
		return a.distance_squared_to(anchor) < b.distance_squared_to(anchor))
	_lit = mini(_pool.size(), nearby.size())
	for i in _pool.size():
		_pool[i].visible = i < _lit
		if i < _lit:
			_pool[i].position = nearby[i]


func _apply_climate(mode: String) -> void:
	_lighting = mode
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.84
	env.glow_enabled = true
	env.glow_intensity = 0.12
	env.glow_bloom = 0.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR

	match mode:
		"winter":
			env.background_color = Color("131e2e")
			env.ambient_light_color = Color("6b88b8")
			env.ambient_light_energy = 0.62
			env.fog_light_color = Color("1b2b42")
			env.fog_density = 0.011
			_sun.light_color = Color("b6d2ff")
			_sun.light_energy = 0.85
			_sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
		"spring", "spring_inn", "spring_village":
			env.background_color = Color("6d8f86")
			env.ambient_light_color = Color("c9d9c5")
			env.ambient_light_energy = 0.78
			env.fog_light_color = Color("b5cfc4")
			env.fog_density = 0.006
			_sun.light_color = Color("fff0cc")
			_sun.light_energy = 1.25
			_sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
		"fire":
			env.background_color = Color("3a2b20")
			env.ambient_light_color = Color("b08a68")
			env.ambient_light_energy = 0.70
			env.fog_light_color = Color("543d2c")
			env.fog_density = 0.009
			_sun.light_color = Color("ffbc78")
			_sun.light_energy = 1.15
			_sun.rotation_degrees = Vector3(-42.0, 42.0, 0.0)
		"war_camp", "camp", "autumn", "dust":
			env.background_color = Color("44404b")
			env.ambient_light_color = Color("a6acc0")
			env.ambient_light_energy = 0.75
			env.fog_light_color = Color("89827b")
			env.fog_density = 0.006
			_sun.light_color = Color("ffdbac") if mode == "autumn" else Color("ffdfb9")
			_sun.light_energy = 0.96
			_sun.rotation_degrees = Vector3(-44.0, 34.0, 0.0)
		"evening", "sunset":
			env.background_color = Color("876666")
			env.ambient_light_color = Color("d2c4c4")
			env.ambient_light_energy = 0.71
			env.fog_light_color = Color("d7a17f") if mode == "evening" else Color("ab554a")
			env.fog_density = 0.006
			_sun.light_color = Color("ffa870") if mode == "evening" else Color("ff945b")
			_sun.light_energy = 0.81
			_sun.rotation_degrees = Vector3(-29.0, 71.0 if mode == "evening" else 46.0, 0.0)
		"night", "curfew", "vault", "moon", "storm", "siege":
			env.background_color = Color("0c1220")
			env.ambient_light_color = Color("899ac1") if mode == "vault" else Color("7185ad")
			env.ambient_light_energy = 0.65 if mode == "vault" else 0.56
			env.fog_light_color = Color("141d30")
			env.fog_density = 0.018
			_sun.light_color = Color("8baae0")
			_sun.light_energy = 0.58
			_sun.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
			if mode == "siege":
				env.fog_light_color = Color("733627")
				env.fog_density = 0.014
				_sun.light_color = Color("e4b39f")
			elif mode == "storm":
				env.fog_light_color = Color("40586a")
				env.fog_density = 0.012
				_sun.light_color = Color("afbfcf")
				_sun.light_energy = 0.66
		"summer", "coast", "pine":
			env.background_color = Color("607e72")
			env.ambient_light_color = Color("dcdfbd")
			env.ambient_light_energy = 0.8
			env.fog_light_color = Color("a3cab2") if mode != "coast" else Color("8dbbcb")
			env.fog_density = 0.007
			_sun.light_color = Color("ffe2a1")
			_sun.light_energy = 1.16
			_sun.rotation_degrees = Vector3(-55.0, -18.0, 0.0)
		"mist", "overcast", "rain":
			env.background_color = Color("506171")
			env.ambient_light_color = Color("b6c9d5")
			env.ambient_light_energy = 0.76
			env.fog_light_color = Color("8fa7b3") if mode != "rain" else Color("566978")
			env.fog_density = 0.009 if mode == "mist" else 0.008
			if mode == "mist":
				env.fog_mode = Environment.FOG_MODE_DEPTH
				env.fog_depth_begin = 13.5
				env.fog_depth_end = 28.0
				env.fog_depth_curve = 1.25
				env.fog_density = 0.47
			_sun.light_color = Color("bdcde1")
			_sun.light_energy = 0.76
			_sun.rotation_degrees = Vector3(-54.0, -32.0, 0.0)
		_:
			env.background_color = Color("2b3842")
			env.ambient_light_color = Color("b8c4cf")
			env.ambient_light_energy = 0.75
			env.fog_light_color = Color("7e94a6")
			env.fog_density = 0.007
			_sun.light_color = Color("fff2db")
			_sun.light_energy = 1.1
			_sun.rotation_degrees = Vector3(-50.0, 20.0, 0.0)
	# GL Compatibility 的 3D 色调映射在低动态范围下需要给叠加火光留出亮度。
	var daylight := mode in ["summer", "spring", "spring_inn", "spring_village", "coast", "pine"]
	if daylight:
		# 近景保留暗部和脸部层次，光雾只向远处递增。
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = 13.0
		env.fog_depth_end = 32.0
		env.fog_depth_curve = 1.8
		env.fog_density = 0.25
	env.ambient_light_energy *= 0.56 if daylight else 0.68
	_sun.light_energy *= 0.49 if daylight else 0.62
	_env_node.environment = env
