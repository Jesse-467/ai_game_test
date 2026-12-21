@tool
extends "res://world/view3d/contraptions/piece.gd"
## 撬松驿道坡石和车队经过是两段相隔很远的镜头。太行山石另读自己的通行口。
var _stone: Node3D
var _chips: Array[Node3D] = []
var _lane := 0.0
var _bank := -1.0
var _dust_origin := Vector3.ZERO


func model() -> Vector2:
	match site:
		"t3_rock":
			peak_height = 1.78
			_slope()
			return Vector2(4, 2)
		"t3_boulder":
			peak_height = 1.62
			_passage()
			return Vector2(3, 2)
		"t3_convoy":
			peak_height = 1.29
			_intercept()
	return Vector2(3, 1)


func _slope() -> void:
	duration = 0.789
	for i in 9:
		var x := (i - 4) * 0.354
		var high := 0.232 + maxf(0.0, (0.612 - x) * 0.197)
		kit.rock(frame, Vector3(x, high * 0.43, cos(i * 2.157) * 0.291),
			Vector3(0.842, high, 1.123), "stone_wall" if i % 3 else "stone", Vector3.UP * (i * 0.523))
	for i in 8:
		var twig := Vector3((i - 3.5) * 0.474, 0.037, 0.72 + sin(i * 2.138) * 0.1)
		kit.strip(frame, twig, twig + Vector3(0.107, 0.174 + (i % 3) * 0.075, -0.048), 0.06, "leaf")
	_stone = pivot(frame)
	kit.rock(_stone, Vector3.ZERO, Vector3(1.219, 1.257, 1.327))
	kit.rock(_stone, Vector3(0.074, 0.031, 0.502), Vector3(0.529, 0.501, 0.274),
		"stone", Vector3(0.21, -0.136, 0.276))
	_grit(Vector3(0.239, 0.23, 0.13))


func _passage() -> void:
	duration = 0.67
	var lane := passage if passage.has_area() else Rect2(-1.0 / 6.0, -0.5, 1.0 / 3.0, 1.0)
	var left := lane.position.x * 3.0
	var right := lane.end.x * 3.0
	_bank = (-1.5 + left) * 0.5
	_lane = (left + right) * 0.5
	_side_bank(_bank, left + 1.5, false)
	_side_bank((right + 1.5) * 0.5, 1.5 - right, true)
	_stone = pivot(frame)
	# 山石最终停在旧道西肩，两侧石墩留在原有阻挡范围内。
	var width := minf(right - left, left + 1.5) * 0.917
	kit.rock(_stone, Vector3.ZERO, Vector3(width, 1.178, 1.402))
	kit.rock(_stone, Vector3(-0.093, 0.119, 0.42), Vector3(width * 0.589, 0.672, 0.478),
		"stone", Vector3(0.312, 0.107, -0.162))
	_grit(Vector3(_bank, 0.185, 0.134))


func _side_bank(center: float, width: float, tall: bool) -> void:
	for i in 4:
		var h := 0.273 + 0.069 * (i % 2)
		var at := Vector3(center, h * 0.422, (i - 1.5) * 0.411)
		kit.rock(frame, at, Vector3(width * 0.953, h, 0.743))
	if tall:
		kit.rock(frame, Vector3(center, 0.663, -0.04), Vector3(width * 0.884, 1.084, 1.323))
		kit.rock(frame, Vector3(center, 0.367, 0.624), Vector3(width * 0.766, 0.436, 0.623), "stone")


func _intercept() -> void:
	duration = 0.759
	_stone = pivot(mechanism)
	kit.rock(_stone, Vector3.ZERO, Vector3(0.904, 0.935, 0.892))
	kit.rock(_stone, Vector3(0.048, 0.022, 0.34), Vector3(0.37, 0.36, 0.201), "stone")
	_grit(Vector3(-0.875, 0.093, 0.0))


func _grit(at: Vector3) -> void:
	_dust_origin = at
	for i in 7:
		var chip := pivot(mechanism, at)
		kit.rock(chip, Vector3.ZERO, Vector3(0.063, 0.092, 0.084) * (0.81 + 0.223 * (i % 3)),
			"stone" if i % 2 else "stone_wall")
		_chips.append(chip)


func spent(already_used: bool) -> void:
	if site == "t3_rock":
		_stone.visible = not already_used


func pose(progress: float, _time: float) -> void:
	match site:
		"t3_rock":
			var shifted := smoothstep(0.065, 0.831, progress)
			var settle := sin(PI * smoothstep(0.764, 1.0, progress))
			_stone.position = Vector3(-0.609 + 1.013 * shifted, 0.953 - 0.213 * shifted + settle * 0.062,
				-0.122 + 0.173 * shifted)
			_stone.rotation.z = -1.549 * shifted + 0.042 * settle
		"t3_boulder":
			var effort := smoothstep(0.018, 0.453, progress)
			_stone.position = Vector3(lerpf(_lane, _bank, effort),
				0.556 + 0.248 * effort + 0.242 * sin(effort * PI), -0.047)
			_stone.rotation.z = 0.221 * sin(effort * PI)
		"t3_convoy":
			_roll(progress)
	_scatter(progress)


func _roll(progress: float) -> void:
	_stone.visible = stage == Stage.PLAYING and progress < 0.926
	if not _stone.visible:
		return
	var r := 1.0 - pow(1.0 - minf(progress / 0.86, 1.0), 1.32)
	var landing := smoothstep(0.0, 0.32, progress)
	var bounce := sin(PI * smoothstep(0.311, 0.64, progress))
	var fracture := 1.0 - smoothstep(0.687, 0.928, progress)
	_stone.scale = Vector3.ONE * maxf(0.01, fracture)
	_stone.position = Vector3(0.921 - 1.822 * r, 0.44 * fracture + (1.0 - landing) * 0.296 + 0.094 * bounce, 0.0)
	_stone.rotation.z = r * 4.11


func _scatter(progress: float) -> void:
	var start := 0.596 if site == "t3_convoy" else 0.284
	for i in _chips.size():
		var chip := _chips[i]
		var t := smoothstep(start + i % 3 * 0.033, 0.919 + (i % 3) * 0.032, progress)
		chip.visible = t > 0.0 and t < 1.0
		if not chip.visible:
			continue
		chip.position = _dust_origin + Vector3(0.331 * cos(i * 2.412) * t,
			(0.617 + 0.136 * (i % 4)) * t * (1.0 - t), 0.376 * sin(i * 2.412) * t)
		chip.rotation.x = t * 5.0
		chip.scale = Vector3.ONE * maxf(0.018, 1.0 - t * t)
