@tool
extends "res://world/view3d/contraptions/piece.gd"
## 朱雀门南墙。拒马与城防沙盘只读各自的旗标，互不代开。
const RANKS := [0, 1, 2, 5, 8, 7, 6, 3, 4]
var _rows: Array[Node3D] = []
var _lamps: Array[Node3D] = []
var _lines: Array[Node3D] = []
var _pennant: Node3D


func model() -> Vector2:
	if site in ["t7_stakes", "t7_stakes_second"]:
		peak_height = 0.95
		duration = 0.979
		_carts()
		return Vector2(6, 1)
	peak_height = 1.16
	duration = 1.537
	_table()
	return Vector2(4, 2)


func _carts() -> void:
	for side: float in [-1, 1]:
		var cart := pivot(frame, Vector3(side * 1.469, 0, 0))
		kit.box(cart, Vector3.UP * 0.213, Vector3(2.773, 0.129, 0.552), "wood_dark")
		kit.box(cart, Vector3.UP * 0.304, Vector3(2.69, 0.087, 0.479), "iron")
		for x: float in [-0.919, 0.919]:
			for z: float in [-0.346, 0.346]:
				var hub := Vector3(x, 0.191, z)
				var forward := Vector3(PI * 0.5, 0, 0)
				kit.drum(cart, hub, 0.345, 0.126, "wood_warm", forward)
				kit.band(cart, hub, 0.396, 0.126, "iron", forward)
				kit.drum(cart, hub, 0.117, 0.185, "bronze", forward)
		for x: float in [-1.23, 1.23]:
			kit.box(cart, Vector3(x, 0.263, 0), Vector3(0.121, 0.204, 0.608), "bronze")
		kit.box(cart, Vector3(0, 0.255, 0.298), Vector3(0.291, 0.224, 0.048), "banner_red")
		kit.box(cart, Vector3(0, 0.268, 0.327), Vector3(0.106, 0.106, 0.027), "gold_trim",
			Vector3(0, 0, PI / 4))
	for z: float in [-0.142, 0.142]:
		var row := pivot(mechanism, Vector3(0, 0.346, z))
		for j in 9:
			var x := (j - 4) * 0.614
			kit.box(row, Vector3(x, 0.223, 0), Vector3(0.135, 0.449, 0.115), "iron")
			kit.box(row, Vector3(x, 0.438, 0), Vector3(0.123, 0.123, 0.094), "patina",
				Vector3(0, 0, PI / 4))
			kit.box(row, Vector3(x, 0.337, 0), Vector3(0.144, 0.036, 0.121), "bronze")
		_rows.append(row)


func _table() -> void:
	for x: float in [-1.583, 1.583]:
		kit.box(frame, Vector3(x, 0.173, 0.0), Vector3(0.265, 0.348, 1.537), "wood_dark")
	kit.box(frame, Vector3.UP * 0.409, Vector3(3.909, 0.188, 1.911), "carved")
	kit.box(frame, Vector3.UP * 0.512, Vector3(3.782, 0.047, 1.798), "path")
	for x: float in [-1.763, 1.763]:
		kit.box(frame, Vector3(x, 0.559, 0), Vector3(0.081, 0.083, 1.624), "wood_warm")
		for i in 5:
			var tower := Vector3(x * 0.815, 0.613, (i - 2) * 0.317)
			kit.box(frame, tower, Vector3(0.228, 0.164, 0.309), "stone_wall")
			kit.box(frame, tower + Vector3.UP * 0.101, Vector3(0.239, 0.052, 0.161), "iron")
	for z: float in [-0.836, 0.836]:
		kit.box(frame, Vector3(0, 0.553, z), Vector3(3.625, 0.079, 0.1), "wood_dark")
		kit.box(frame, Vector3(0, 0.596, z), Vector3(3.563, 0.013, 0.037), "bronze")
	for i in 9:
		var at := _square(i)
		kit.drum(frame, at, 0.236, 0.051, "bronze")
		kit.band(frame, at + Vector3.UP * 0.026, 0.228, 0.022, "patina")
		var light := pivot(mechanism, at + Vector3.UP * 0.034)
		kit.bead(light, Vector3.ZERO, Vector3(0.151, 0.119, 0.151), "gleam")
		kit.band(light, Vector3.ZERO, 0.212, 0.022, "gold_trim")
		_lamps.append(light)
		if i != 4:
			var line := pivot(mechanism, _square(4))
			kit.strip(line, Vector3.ZERO, at - _square(4), 0.032, "gold_trim")
			_lines.append(line)
	_pennant = pivot(mechanism, _square(4))
	kit.drum(_pennant, Vector3.UP * 0.277, 0.042, 0.549, "bronze")
	kit.box(_pennant, Vector3(0.178, 0.396, 0), Vector3(0.317, 0.21, 0.032), "banner_red")
	kit.box(_pennant, Vector3(0.174, 0.402, 0.019), Vector3(0.085, 0.085, 0.02), "gold_trim",
		Vector3(0, 0, PI / 4))


func _square(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 0.849, 0.561, (floori(i / 3.0) - 1) * 0.512)


func pose(progress: float, _time: float) -> void:
	if stage == Stage.SEALED:
		return
	if _rows.is_empty():
		_illuminate(progress)
		return
	for i in _rows.size():
		var side := -1.0 if i == 0 else 1.0
		var raised := smoothstep(0.216 * i, 0.615 + i * 0.238, progress)
		var set := smoothstep(0.617 + i * 0.204, 0.795 + i * 0.205, progress)
		_rows[i].rotation.z = side * (0.998 - 0.769 * raised + 0.091 * set)
		_rows[i].position.y = 0.349 + 0.032 * raised - 0.029 * set


func _illuminate(progress: float) -> void:
	for rank in RANKS.size():
		var lamp := _lamps[RANKS[rank]]
		var rise := smoothstep(rank * 0.075, rank * 0.075 + 0.123, progress)
		lamp.visible = rise > 0.02
		lamp.scale = Vector3.ONE * maxf(0.01, rise + sin(PI * rise) * 0.376)
	var spread := smoothstep(0.61, 0.895, progress)
	for line in _lines:
		line.visible = spread > 0.016
		line.scale = Vector3.ONE * maxf(spread, 0.01)
	_pennant.visible = progress > 0.794
	_pennant.scale.y = maxf(0.014, smoothstep(0.794, 1.0, progress))
