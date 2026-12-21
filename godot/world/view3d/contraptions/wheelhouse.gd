@tool
extends "res://world/view3d/contraptions/piece.gd"
## 西偏厅锻炉、洛阳铜闸和郿坞东廊。铜轮在同一斜面依次止转。
const PITCH := 0.88
const BRAKING := 0.418

var _wheels: Array[Node3D] = []
var _lights: Array[Node3D] = []
var _starts := PackedFloat32Array()
var _rates := PackedFloat32Array()
var _angles := PackedFloat32Array()
var _release: Node3D
var _heat: Node3D
var _flames: Array[Node3D] = []


func model() -> Vector2:
	cycles = true
	if site == "t2_furnace":
		peak_height = 1.66
		duration = 1.16
		_smelter()
		return Vector2(3, 3)
	var long_bank := site == "t7_crossbows"
	peak_height = 1.44 if long_bank else 1.70
	duration = 1.48 if long_bank else 1.03
	_drums(long_bank)
	return Vector2(5, 2) if long_bank else Vector2(3, 3)


func _drums(long_bank: bool) -> void:
	var width := 4.74 if long_bank else 2.76
	var depth := 1.06 if long_bank else 1.46
	var feet := 1.69 if long_bank else 2.47
	kit.box(frame, Vector3.UP * 0.088, Vector3(width, 0.176, feet), "stone_wall")
	kit.box(frame, Vector3.UP * 0.218, Vector3(width - 0.16, 0.122, feet - 0.14), "wood_dark")
	for x: float in [-1, 1]:
		var at := x * (width * 0.5 - 0.24)
		kit.box(frame, Vector3(at, 0.643, -0.24), Vector3(0.21, 0.76, 0.31), "wood_warm")
		kit.strip(frame, Vector3(at, 0.258, -0.67),
			Vector3(at, 1.036, -0.122), 0.149, "wood_dark")
	var middle := Vector3(0, 0.825 if long_bank else 0.928, 0.023)
	var face := Vector3(PITCH, 0, 0)
	var back := pivot(frame, middle, face)
	kit.box(back, Vector3.ZERO, Vector3(width, 0.165, depth), "wood_dark")
	kit.box(back, Vector3.UP * 0.086, Vector3(width - 0.125, 0.044, depth - 0.10), "iron")
	for sign_z: float in [-1, 1]:
		var rim := Vector3(0, 0.12, (depth * 0.5 - 0.043) * sign_z)
		kit.box(back, rim, Vector3(width, 0.066, 0.068), "bronze")
		for i in (9 if long_bank else 5):
			var px := (i - (4 if long_bank else 2)) * 0.531
			kit.drum(back, rim + Vector3(px, 0.037, 0), 0.052, 0.022, "gold_trim")
	var bank := pivot(mechanism, middle, face)
	var pitch := 0.497 if long_bank else 0.815
	for i in (9 if long_bank else 3):
		var x := (i - (4 if long_bank else 1)) * pitch
		var rise := (-0.5 if i % 2 else 0.5) * pitch * tan(PI / 8)
		_wheel(bank, Vector3(x, 0.19, rise), 0.572 if long_bank else 0.932)
	_release = pivot(mechanism, Vector3(0, 0.38, feet * 0.46))
	kit.box(_release, Vector3.ZERO, Vector3(width * 0.72, 0.116, 0.104), "bronze")
	for x: float in [-0.25, 0, 0.25]:
		kit.box(_release, Vector3(width * x, 0.0, 0.032), Vector3(0.18, 0.161, 0.106), "patina")


func _smelter() -> void:
	kit.box(frame, Vector3.UP * 0.095, Vector3(2.78, 0.19, 2.67), "stone_wall")
	kit.drum(frame, Vector3.UP * 0.253, 2.41, 0.157, "iron")
	kit.drum(frame, Vector3.UP * 0.568, 1.84, 0.59, "stone_wall")
	kit.drum(frame, Vector3.UP * 0.995, 1.55, 0.344, "bronze")
	kit.drum(frame, Vector3.UP * 1.172, 1.35, 0.055, "cinder")
	kit.band(frame, Vector3.UP * 1.19, 1.64, 0.084, "patina")
	kit.band(frame, Vector3.UP * 0.839, 1.95, 0.099, "bronze")
	for side: float in [-1, 1]:
		var holder := Vector3(side * 0.88, 0.637, 0.876)
		kit.box(frame, holder - Vector3(0, 0.1, 0.104), Vector3(0.51, 0.7, 0.31), "wood_dark")
		kit.strip(frame, Vector3(side * 1.09, 0.31, -1.101),
			Vector3(side * 1.09, 0.985, -1.101), 0.23, "bronze", true)
		kit.strip(frame, Vector3(side * 1.09, 0.984, -1.1),
			Vector3(side * 0.38, 0.988, -0.39), 0.216, "bronze", true)
		kit.band(frame, Vector3(side * 1.09, 0.925, -1.1), 0.279, 0.055, "patina")
		_wheel(pivot(mechanism, holder, Vector3(PITCH, 0, 0)), Vector3.UP * 0.128, 0.806)
	_heat = pivot(mechanism, Vector3.UP * 1.198)
	kit.drum(_heat, Vector3.UP * 0.021, 1.114, 0.05, "ember")
	kit.band(_heat, Vector3.UP * 0.047, 0.966, 0.033, "fire_core")
	for i in 7:
		var angle := i * TAU / 7.0
		var flame := pivot(_heat, Vector3(cos(angle), 0, sin(angle)) * 0.295)
		kit.box(flame, Vector3.UP * 0.151, Vector3(0.173, 0.298, 0.155), "fire_core",
			Vector3(0.13, angle, 0.195))
		kit.box(flame, Vector3(0.08, 0.147, 0), Vector3(0.096, 0.201, 0.099), "gleam")
		_flames.append(flame)
	_release = pivot(mechanism, Vector3(0, 0.449, 1.035))
	kit.box(_release, Vector3.ZERO, Vector3(1.78, 0.112, 0.136), "bronze")
	kit.box(_release, Vector3(0, 0.015, 0.068), Vector3(0.32, 0.202, 0.13), "carved")


func _wheel(bank: Node3D, at: Vector3, diameter: float) -> void:
	var disc := pivot(bank, at)
	disc.scale = Vector3(diameter, 1.0, diameter)
	var color := "bronze" if _wheels.size() % 2 == 0 else "patina"
	kit.band(disc, Vector3.ZERO, 0.823, 0.086, color)
	kit.band(disc, Vector3.UP * 0.041, 0.734, 0.035, "gold_trim")
	for i in 8:
		var angle := i * TAU / 8
		var outward := Vector3(sin(angle), 0, cos(angle))
		kit.box(disc, outward * 0.431, Vector3(0.126, 0.093, 0.129), color, Vector3.UP * angle)
		if i % 2 == 0:
			kit.strip(disc, Vector3.ZERO, outward * 0.378, 0.081, color)
			kit.drum(disc, outward * 0.238 + Vector3.UP * 0.046, 0.057, 0.023, "gold_trim")
	kit.drum(disc, Vector3.ZERO, 0.269, 0.143, color)
	kit.drum(disc, Vector3.UP * 0.085, 0.162, 0.036, "iron")
	var glint := pivot(disc, Vector3.UP * 0.111)
	kit.drum(glint, Vector3.ZERO, 0.12, 0.029, "fire_core")
	_rates.append((1.0 if _wheels.size() % 2 == 0 else -1.0) * 0.906 / diameter)
	_angles.append(_detent(_wheels.size()))
	_wheels.append(disc)
	_lights.append(glint)


func begin_change() -> void:
	_starts = _angles.duplicate()


func _detent(index: int) -> float:
	return 0.0 if index % 2 == 0 else PI / 8.0


func pose(progress: float, time: float) -> void:
	if stage == Stage.SEALED:
		return
	for i in _wheels.size():
		var angle := _detent(i)
		var delay := 0.562 * i / maxf(_wheels.size() - 1, 1)
		var halt := clampf((progress - delay) / BRAKING, 0.0, 1.0)
		if stage == Stage.WAITING:
			angle += fposmod(time * _rates[i], TAU)
		elif stage in [Stage.PLAYING, Stage.DONE] and not _starts.is_empty():
			# 传至该轮之前保持原速，随后按恒定角减速度滑停。相位与转向都连续。
			var drift := minf(progress, delay) + BRAKING * halt * (1.0 - 0.5 * halt)
			angle = _starts[i] + _rates[i] * duration * drift
		_angles[i] = angle
		_wheels[i].rotation = Vector3.UP * angle
		_lights[i].visible = halt < 0.75 and stage != Stage.STILL
	_release.position.y = (0.449 if _heat else 0.38) - 0.126 * smoothstep(0.62, 0.98, progress)
	if not _heat:
		return
	_heat.visible = progress < 0.805 and stage != Stage.STILL
	if _heat.visible:
		var fuel := 1.0 - smoothstep(0.08, 0.81, progress)
		_heat.scale = Vector3.ONE * maxf(fuel, 0.01)
		for i in _flames.size():
			_flames[i].scale.y = 0.879 + 0.248 * sin(time * 7.7 + i * 1.9) + 0.122 * sin(time * 11.3 - i)
