@tool
extends "res://world/view3d/contraptions/piece.gd"
## 己吾山道。平常是旧木料、灌木与桩头。索具只画在占地内，路面不加线或阻挡。
var _stock: Node3D
var _wedge: Node3D
var _brush: Node3D
var _knot: Node3D
var _sides: Array[Node3D] = []


func model() -> Vector2:
	if site == "t2_log":
		peak_height = 1.15
		_rack()
		return Vector2(3, 1)
	peak_height = 0.75
	_stump()
	return Vector2.ONE


func _rack() -> void:
	for x: float in [-1.02, 1.02]:
		kit.box(frame, Vector3(x, 0.066, 0), Vector3(0.29, 0.132, 0.93), "wood_dark")
		for sign_z: float in [-1, 1]:
			kit.strip(frame, Vector3(x, 0.09, 0.33 * sign_z),
				Vector3(x, 0.91, -0.25 * sign_z), 0.115, "wood_warm")
		kit.box(frame, Vector3(x, 0.35, 0), Vector3(0.2, 0.18, 0.73), "wood_dark")
		kit.box(frame, Vector3(x, 0.35, 0.38), Vector3(0.096, 0.094, 0.055), "bronze")
		kit.box(frame, Vector3(x, 0.12, 0.32), Vector3(0.3, 0.042, 0.062), "iron")
	_stock = pivot(frame, Vector3.UP * 0.68)
	for i in 3:
		var z := 0.0 if i == 2 else (-0.19 if i == 0 else 0.19)
		var y := 0.245 if i == 2 else -0.073
		var length := 2.73 - 0.065 * i
		var rod := pivot(_stock, Vector3(0, y, z), Vector3(0, 0, PI * 0.5))
		kit.drum(rod, Vector3.ZERO, 0.354, length, "wood_warm" if i == 2 else "wood_dark")
		for side: float in [-1, 1]:
			kit.drum(rod, Vector3.UP * (length * 0.5 * side), 0.302, 0.012, "wood_warm")
			kit.band(rod, Vector3.UP * ((length * 0.5 + 0.006) * side), 0.178, 0.013, "straw")
			kit.band(rod, Vector3.UP * (0.81 * side), 0.407, 0.044, "grain")
	_wedge = pivot(mechanism, Vector3(0.5, 0.52, 0.35))
	kit.box(_wedge, Vector3.ZERO, Vector3(0.18, 0.34, 0.105), "wood_warm", Vector3(0, 0, -0.27))
	kit.box(_wedge, Vector3.UP * 0.14, Vector3(0.21, 0.07, 0.136), "bronze")
	_knot = pivot(mechanism, Vector3(0, 0.72, 0.387))
	kit.band(_knot, Vector3.ZERO, 0.141, 0.039, "bronze", Vector3(PI * 0.5, 0, 0))
	for side: float in [-1, 1]:
		var loop := pivot(mechanism, Vector3(side * 0.81, 0.79, 0.383))
		kit.strip(loop, Vector3.ZERO, Vector3.RIGHT, 0.031, "straw", true)
		_sides.append(loop)


func _stump() -> void:
	duration = 0.72
	for x: float in [-0.29, 0.29]:
		var h := 0.72 if x < 0 else 0.56
		kit.drum(frame, Vector3(x, h * 0.5, -0.04), 0.223, h, "wood_dark")
		kit.drum(frame, Vector3(x, h + 0.003, -0.04), 0.202, 0.012, "wood_warm")
		kit.drum(frame, Vector3(x, 0.33, -0.04), 0.238, 0.093, "iron")
		kit.band(frame, Vector3(x, 0.28, -0.04), 0.264, 0.034, "bronze")
		var anchor := pivot(mechanism, Vector3(x, 0.341, 0.084))
		kit.strip(anchor, Vector3.ZERO, Vector3.RIGHT, 0.038, "iron", true)
		for n in 3:
			kit.band(anchor, Vector3((n + 0.55) / 3, 0, 0), 0.123, 0.026,
				"bronze", Vector3(PI * 0.5, 0, 0))
		_sides.append(anchor)
	_knot = pivot(mechanism, Vector3(0, 0.19, 0.085))
	kit.band(_knot, Vector3.ZERO, 0.138, 0.039, "bronze", Vector3(PI * 0.5, 0, 0))
	_brush = pivot(frame, Vector3(0, 0, 0.217))
	for i in 11:
		var x := (i - 5) * 0.074
		var tuft := Vector3(x, 0.035, sin(i * 1.8) * 0.103)
		var tip := tuft + Vector3(sin(i * 1.3) * 0.086, 0.207 + i % 4 * 0.069, -0.083)
		kit.strip(_brush, tuft, tip, 0.047, "straw" if i % 3 else "leaf")


func pose(progress: float, _time: float) -> void:
	var pull := smoothstep(0.04, 0.68, progress)
	var settle := smoothstep(0.66, 1.0, progress)
	if site == "t2_log":
		_wedge.position.y = 0.52 - 0.37 * pull
		_wedge.rotation.z = -1.24 * pull
		_stock.position.z = 0.049 * pull
		_stock.rotation.x = 0.13 * pull - 0.05 * settle
		_knot.position.y = 0.43 + pull * 0.38 - 0.036 * settle
	else:
		_knot.position.y = 0.096 + pull * 0.267 - 0.027 * settle
		_brush.scale.y = 0.78 + 0.42 * settle
		_brush.rotation.x = -0.34 * settle
	for half in _sides:
		var line := _knot.position - half.position
		half.scale.x = line.length()
		half.rotation.z = atan2(line.y, line.x)
