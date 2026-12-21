@tool
extends "res://world/view3d/contraptions/piece.gd"
## 废驿。玩家叩击的是积雪地板，西侧板墙沿实际通行口向内倒伏。
## 两处读同一个开窖标记，门内的药罐与服药决定仍归剧情。
const SLATS := 6
var _panels: Array[Node3D] = []
var _boards: Array[Node3D] = []
var _powder: Array[Node3D] = []
var _scraps: Array[Node3D] = []
var _seam := 0.0


func model() -> Vector2:
	duration = 0.707
	peak_height = 1.68
	var span := bounds.size / float(Grid.TILE)
	var wall_x := passage.get_center().x * span.x
	_seam = span.x * 0.5 - 0.841
	_screen(wall_x, passage.size.y * span.y)
	_loose_planks()
	_chips()
	return span


func _screen(x: float, length: float) -> void:
	var pitch := length / SLATS
	for i in SLATS:
		var offset := (i + 0.5) * pitch - length * 0.5
		var section := pivot(frame, Vector3(x, 0.043, offset))
		var height := 1.359 - 0.073 * (i % 3) + 0.019 * sin(i * 5.08)
		var side := 1.0 if i % 2 == 0 else -1.0
		kit.box(section, Vector3.UP * (height * 0.5), Vector3(0.082, height, pitch - 0.019),
			"wood_warm" if i % 3 else "wood_dark")
		kit.box(section, Vector3(0, height, -0.066 * side), Vector3(0.079, 0.086, 0.199),
			"carved", Vector3(-0.061 * side, 0, 0))
		for y: float in [0.363, 0.983]:
			kit.box(section, Vector3(0.046, y, 0), Vector3(0.04, 0.09, pitch - 0.01), "wood_dark")
			kit.drum(section, Vector3(0.074, y, 0), 0.053, 0.041, "iron", Vector3(0, 0, PI * 0.5))
		_panels.append(section)
	for side: float in [-1, 1]:
		# 门框贴在原有墙端，倒下后门内只余铺在地面的旧木。
		var edge := Vector3(x, 0.769, side * (length * 0.5 + 0.06))
		kit.box(frame, edge, Vector3(0.337, 1.538, 0.159), "wood_dark")
		kit.box(frame, edge + Vector3.UP * 0.602, Vector3(0.38, 0.165, 0.173), "bronze")
		kit.box(frame, edge + Vector3.UP * 0.764, Vector3(0.414, 0.066, 0.192), "snow_coping")


func _loose_planks() -> void:
	kit.box(frame, Vector3(_seam, 0.012, 0), Vector3(1.498, 0.024, 1.177), "dark_ink")
	for i in 5:
		var z := (i - 2) * 0.223
		kit.box(frame, Vector3(_seam, 0.026, z), Vector3(0.665, 0.015, 0.131), "wood_dark")
		for side: float in [-1, 1]:
			var half := pivot(frame)
			var length := 0.517 + 0.039 * sin(i * 1.317) * side
			kit.box(half, Vector3(side * length * 0.5, 0, 0),
				Vector3(length, 0.039, 0.208), "carved" if i % 3 else "wood_warm")
			kit.strip(half, Vector3(side * 0.037, -0.003, 0.075),
				Vector3(-side * 0.039, -0.002, 0.093), 0.029, "wood_dark")
			if i % 2 == 0:
				kit.drum(half, Vector3(side * 0.385, 0.025, 0), 0.043, 0.013, "iron")
			_boards.append(half)
			var frost := pivot(half, Vector3(0.264 * side, 0.033, 0))
			kit.rock(frost, Vector3.ZERO, Vector3(0.491, 0.079, 0.239), "snow_coping")
			_powder.append(frost)
	# 半掩的旧铜环留在一块横板上，碎裂后随横板一起滑走。
	var buckle := _boards[5]
	kit.box(buckle, Vector3(0.182, 0.019, 0), Vector3(0.211, 0.018, 0.136), "iron")
	kit.band(buckle, Vector3(0.169, 0.07, 0), 0.149, 0.025, "bronze", Vector3(0.25, 0, 0))
	for i in 8:
		var edge := Vector3(_seam + (i % 4 - 1.5) * 0.376, 0.035, -0.659 if i < 4 else 0.659)
		kit.rock(frame, edge, Vector3(0.472, 0.077, 0.224), "snow_coping")


func _chips() -> void:
	for i in 9:
		var chip := pivot(mechanism)
		if i % 2:
			kit.rock(chip, Vector3.ZERO, Vector3(0.116, 0.052, 0.103), "snow_coping")
		else:
			kit.box(chip, Vector3.ZERO, Vector3(0.164, 0.028, 0.047), "wood_warm")
		_scraps.append(chip)


func pose(progress: float, _clock_time: float) -> void:
	for i in _panels.size():
		var wait := absf(i - 2.5) * 0.019
		var fall := smoothstep(wait + 0.051, wait + 0.411, progress)
		var bounce := sin(PI * smoothstep(wait + 0.414, wait + 0.62, progress))
		_panels[i].rotation.z = PI * 0.5 * fall - 0.049 * bounce
		_panels[i].rotation.y = 0.012 * sin(i * 2.405) * fall
	for i in _boards.size():
		var side := 1.0 if i % 2 else -1.0
		var row := floori(i * 0.5) - 2
		var t := smoothstep(absf(row) * 0.026, 0.58 + i * 0.017, progress)
		var shift := side * (0.021 + (0.122 + 0.035 * cos(i * 1.132)) * t)
		var chip := _boards[i]
		chip.position = Vector3(_seam + shift, 0.053 + 0.12 * sin(PI * t), row * (0.223 + 0.027 * t))
		chip.rotation = Vector3(0, -row * side * t * 0.034, side * -0.142 * sin(PI * t))
		var left := 1.0 - smoothstep(0.02, 0.48, t)
		_powder[i].visible = left > 0.01
		_powder[i].scale = Vector3.ONE * maxf(0.01, left)
	_scatter(progress)


func _scatter(progress: float) -> void:
	for i in _scraps.size():
		var t := smoothstep(0.012 * i, 0.596 + i * 0.047, progress)
		var chip := _scraps[i]
		chip.visible = t > 0 and t < 1
		if chip.visible:
			var drift := (0.236 + 0.091 * (i % 4)) * t
			chip.position = Vector3(_seam + cos(2.361 * i) * drift,
				0.096 + (1.45 + 0.378 * (i % 3)) * t * (1.0 - t), sin(2.361 * i) * drift)
			chip.rotation = Vector3(t * 4.825, i * 1.63, t * 5.346)
			chip.scale = Vector3.ONE * maxf(0.015, 1.0 - t * t)
