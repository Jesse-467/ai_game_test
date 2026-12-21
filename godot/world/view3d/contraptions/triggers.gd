@tool
extends "res://world/view3d/contraptions/piece.gd"
## 前廊砖上的暗孔与法场鸢形弩台。暗器动效只留在机关的占地内。
var _shutter: Node3D
var _glint: Node3D
var _wings: Array[Node3D] = []
var _threads: Array[Node3D] = []
var _catch: Node3D
var _pillar: Node3D


func model() -> Vector2:
	if site == "t2_dart_tiles":
		peak_height = 0.24
		_tile()
		return Vector2.ONE
	peak_height = 1.12
	_kite()
	return Vector2(3, 2)


func _tile() -> void:
	duration = 0.54
	cycles = true
	kit.box(frame, Vector3.UP * 0.012, Vector3(0.954, 0.024, 0.951), "iron")
	kit.box(frame, Vector3.UP * 0.026, Vector3(0.903, 0.019, 0.898), "stone")
	_shutter = pivot(mechanism, Vector3.UP * 0.038)
	for z: float in [-0.278, 0.278]:
		kit.box(mechanism, Vector3(0, 0.036, z), Vector3(0.754, 0.012, 0.039), "bronze")
	for x: float in [-0.244, 0, 0.244]:
		kit.drum(mechanism, Vector3(x, 0.039, 0), 0.145, 0.009, "dark_ink")
		kit.band(mechanism, Vector3(x, 0.046, 0), 0.179, 0.014, "patina")
		kit.drum(_shutter, Vector3(x, 0.021, 0), 0.131, 0.017, "bronze")
	_glint = pivot(mechanism)
	kit.box(_glint, Vector3.ZERO, Vector3(0.024, 0.028, 0.268), "celadon",
		Vector3(-0.227, 0, 0))


func _kite() -> void:
	duration = 0.845
	kit.box(frame, Vector3.UP * 0.104, Vector3(2.71, 0.208, 1.695), "stone_wall")
	kit.box(frame, Vector3.UP * 0.268, Vector3(2.486, 0.136, 1.362), "wood_dark")
	kit.box(frame, Vector3.UP * 0.347, Vector3(2.359, 0.038, 1.234), "wood_warm")
	for x: float in [-1.052, 1.052]:
		for z: float in [-0.547, 0.547]:
			kit.drum(frame, Vector3(x, 0.402, z), 0.175, 0.08, "bronze")
			kit.drum(frame, Vector3(x, 0.452, z), 0.089, 0.04, "iron")
	kit.drum(frame, Vector3.UP * 0.461, 0.84, 0.215, "bronze")
	kit.band(frame, Vector3.UP * 0.549, 0.903, 0.044, "patina")
	var turn := 0.0
	if site == "t4_bolt_w":
		turn = 0.175
	elif site == "t4_bolt_e":
		turn = -0.175
	_pillar = pivot(mechanism, Vector3.UP * 0.566, Vector3(0, turn, 0))
	kit.drum(_pillar, Vector3.UP * 0.088, 0.563, 0.18, "iron")
	kit.box(_pillar, Vector3(0, 0.17, -0.107), Vector3(0.324, 0.212, 0.615), "bronze")
	kit.box(_pillar, Vector3(0, 0.27, -0.287), Vector3(0.253, 0.183, 0.24),
		"patina", Vector3(-0.314, 0, 0))
	for side: float in [-1, 1]:
		_wing(side)
	_catch = pivot(_pillar, Vector3(0, 0.299, 0.494))
	kit.bead(_catch, Vector3.ZERO, Vector3(0.177, 0.156, 0.153), "bronze")
	kit.box(_catch, Vector3(0, -0.053, 0.057), Vector3(0.093, 0.209, 0.036), "banner_red")
	kit.box(_catch, Vector3(0, -0.132, 0.079), Vector3(0.095, 0.028, 0.012), "gold_trim")


func _wing(side: float) -> void:
	var shoulder := pivot(_pillar, Vector3(side * 0.111, 0.217, -0.202))
	kit.strip(shoulder, Vector3.ZERO, Vector3(side * 0.615, 0.074, 0.04), 0.126, "patina")
	kit.strip(shoulder, Vector3(side * 0.552, 0.077, 0.04),
		Vector3(side * 1.047, 0.052, 0.311), 0.091, "bronze")
	for i in 4:
		var quill := Vector3(side * (0.201 + i * 0.173), 0.069, 0.044)
		var end := quill + Vector3(side * 0.211, 0.067 + i * 0.024, -0.182 + i * 0.018)
		kit.strip(shoulder, quill, end, 0.083, "gold_trim" if i == 3 else "bronze")
	_wings.append(shoulder)
	for i in 2:
		var thread := pivot(_pillar)
		kit.strip(thread, Vector3.ZERO, Vector3.RIGHT, 0.019, "linen")
		_threads.append(thread)


func pose(progress: float, time: float) -> void:
	if stage == Stage.SEALED:
		return
	if _shutter:
		_seal(progress, time)
	else:
		_fold(progress)


func _seal(progress: float, time: float) -> void:
	var phase := fposmod(time * 0.529 + variant * 0.307, 1.0)
	_shutter.position.z = -0.155 * (1.0 - smoothstep(0.04, 0.87, progress))
	_shutter.position.y = 0.042 - 0.011 * smoothstep(0.74, 1.0, progress)
	_glint.visible = stage == Stage.WAITING and phase < 0.221
	if _glint.visible:
		var t := phase / 0.221
		_glint.position = Vector3((variant % 3 - 1) * 0.244, 0.094 + sin(t * PI) * 0.083, t * 0.327)
		_glint.scale.z = maxf(0.02, sin(t * PI))


func _fold(progress: float) -> void:
	var slack := smoothstep(0.035, 0.497, progress)
	var drop := smoothstep(0.29, 0.987, progress)
	_catch.position = Vector3(0, 0.299 - 0.231 * slack, 0.494 - 0.231 * drop)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var wing := _wings[i]
		wing.rotation = Vector3(0, -0.708 * side * drop, -0.238 * side * drop)
		var tip := wing.transform * Vector3(side * 1.047, 0.052, 0.311)
		var bow := tip.lerp(_catch.position, 0.462) + Vector3.DOWN * 0.148 * slack
		_span(_threads[i * 2], tip, bow)
		_span(_threads[i * 2 + 1], bow, _catch.position)


func _span(thread: Node3D, from: Vector3, to: Vector3) -> void:
	var axis := to - from
	var facing := Basis(Quaternion(Vector3.RIGHT, axis.normalized()))
	thread.transform = Transform3D(facing.scaled_local(Vector3(axis.length(), 1, 1)), from)
