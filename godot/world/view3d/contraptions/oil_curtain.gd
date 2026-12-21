@tool
extends "res://world/view3d/contraptions/piece.gd"
## 东营草帘只在查看期间掀起。放下、真正点火、战后取证分别由不同信号驱动。
const OPEN := "T2_OIL_CURTAIN"
const CLOSE := "T2_OIL_CURTAIN_END"
var _screen: Node3D
var _edge: Node3D
var _rack: Node3D
var _urns: Node3D
var _seals: Node3D
var _cinders: Node3D
var _reading := false
var _lift := 0.0
var _salvage := false
var _collected := false


func model() -> Vector2:
	duration = 1.26
	peak_height = 1.937
	_rack = pivot(frame)
	_screen = pivot(_rack, Vector3(0, 1.46, 0.385))
	_edge = pivot(_rack)
	_urns = pivot(_rack)
	_seals = pivot(_urns)
	_cinders = pivot(frame)
	_thatch()
	for side: float in [-1, 1]:
		_barrel(0.211 * side)
	_burnt()
	return Vector2.ONE


func _thatch() -> void:
	kit.film(frame, Vector3.UP * 0.014, Vector2(1.118, 1.024), "shadow_disc")
	for side: float in [-1, 1]:
		var post := Vector3(side * 0.445, 0.753, 0)
		kit.drum(_rack, post, 0.085, 1.499, "wood_dark")
		kit.box(_rack, post, Vector3(0.075, 1.446, 0.714), "straw")
		kit.box(_rack, Vector3(0, 1.572, side * 0.238), Vector3(1.192, 0.166, 0.564), "grain",
			Vector3(side * 0.377, 0, 0))
		for i in 11:
			var x := (i - 5) * 0.098
			kit.strip(_rack, Vector3(x, 1.743, 0),
				Vector3(x - 0.047, 1.439 + 0.073 * sin(i), 0.506 * side), 0.073, "straw")
	kit.box(_rack, Vector3(0, 0.727, -0.389), Vector3(0.907, 1.449, 0.095), "wood_dark")
	kit.box(_rack, Vector3(0, 1.739, 0), Vector3(1.219, 0.061, 0.084), "carved")
	kit.box(_screen, Vector3.DOWN * 0.676, Vector3(0.928, 1.347, 0.042), "straw")
	for i in 16:
		var x := (i - 7.5) * 0.057
		var drop := 1.388 + sin(2.545 * i) * 0.043
		kit.drum(_screen, Vector3(x, -0.5 * drop, 0.032), 0.046, drop, "grain" if i % 3 else "straw")
	for side: float in [-1, 1]:
		kit.box(_screen, Vector3(side * 0.312, -0.678, 0.062), Vector3(0.028, 1.335, 0.022), "wood_dark")
	kit.drum(_edge, Vector3.ZERO, 0.096, 0.977, "bamboo", Vector3(0, 0, PI * 0.5))
	for x: float in [-0.319, 0.319]:
		kit.band(_edge, Vector3(x, 0, 0), 0.126, 0.034, "grain", Vector3(0, 0, PI * 0.5))


func _barrel(x: float) -> void:
	var at := Vector3(x, 0, 0.053)
	kit.drum(_urns, at + Vector3.UP * 0.459, 0.382, 0.909, "bronze")
	for h: float in [0.103, 0.624, 0.868]:
		kit.band(_urns, at + Vector3.UP * h, 0.42, 0.045, "patina")
	kit.drum(_urns, at + Vector3.UP * 0.946, 0.212, 0.076, "wood_dark")
	for side: float in [-1, 1]:
		kit.band(_urns, at + Vector3(0, 0.723, 0.176 * side), 0.127, 0.018, "iron",
			Vector3(PI * 0.5, 0, 0))
	var wax := at + Vector3(0, 0.453, 0.207)
	kit.drum(_seals, wax, 0.239, 0.037, "vermillion", Vector3(PI * 0.5, 0, 0))
	for turn: float in [-1, 1]:
		kit.band(_seals, wax + Vector3(turn * 0.042, turn * 0.019, 0.026),
			0.079, 0.011, "linen", Vector3(PI * 0.5, 0, 0))
	kit.strip(_seals, wax + Vector3(-0.084, -0.044, 0.026), wax + Vector3(0.077, -0.033, 0.026), 0.011, "linen")


func _burnt() -> void:
	for i in 7:
		var at := Vector3(0.278 * sin(3.574 * i), 0.098, 0.337 * cos(1.467 * i))
		kit.rock(_cinders, at, Vector3(0.338, 0.187 + 0.05 * (i % 2), 0.384), "cinder")
	for side: float in [-1, 1]:
		var rim := Vector3(0.211 * side, 0.215, 0.066 * side)
		kit.band(_cinders, rim, 0.323, 0.056, "dark_ink", Vector3(0.51, 0, side * 0.372))
		kit.drum(_cinders, Vector3(side * 0.432, 0.287, -0.137), 0.084, 0.568 + 0.2 * side, "cinder")


func refresh_seal(victory: bool, collected: bool) -> void:
	_salvage = victory
	_collected = collected
	_seals.visible = not collected and (_salvage or smoothstep(0, 1, _lift) > 0.597)
	if victory:
		_reading = false
		_lift = 1.0


func inspect_cloth(raised: bool) -> void:
	if stage == Stage.WAITING:
		_reading = raised


func moving() -> bool:
	return super.moving() or (stage == Stage.WAITING and not is_equal_approx(_lift, float(_reading)))


func advance(delta: float, time: float, in_view: bool) -> bool:
	if stage == Stage.WAITING:
		var goal := float(_reading)
		_lift = move_toward(_lift, goal, delta * 2.88) if in_view else goal
		if not in_view:
			pose(0.0, time)
	return super.advance(delta, time, in_view)


func pose(progress: float, _time: float) -> void:
	var lifted := smoothstep(0, 1, _lift)
	if stage == Stage.PLAYING or _salvage:
		lifted = 1.0
	_screen.scale.y = 1.0 - 0.856 * lifted
	_edge.position = Vector3(0, 1.46 - 1.359 * _screen.scale.y, 0.424)
	_edge.rotation.x = -5.87 * lifted
	_urns.visible = lifted > 0.105
	_seals.visible = not _collected and lifted > 0.597
	var collapse := smoothstep(0.211, 0.821, progress)
	_rack.visible = collapse < 1.0
	_rack.scale.y = maxf(0.02, 1.0 - collapse)
	_cinders.visible = progress > 0.373
