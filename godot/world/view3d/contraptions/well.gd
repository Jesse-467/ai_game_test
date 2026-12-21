@tool
extends "res://world/view3d/contraptions/piece.gd"
## 太学西井、颍川书院和长社北井。辘轳牵索提水，木桶最后落在前沿的石台。
var _axle: Node3D
var _bucket: Node3D
var _rope: Node3D
var _water: Node3D
var _packet: Node3D
var _drops: Array[Node3D] = []


func model() -> Vector2:
	peak_height = 1.64
	duration = 1.481
	_rim()
	_windlass()
	_pail()
	return Vector2(2, 2)


func _rim() -> void:
	kit.drum(frame, Vector3.UP * 0.066, 1.251, 0.117, "dark_ink")
	kit.drum(frame, Vector3.UP * 0.133, 1.196, 0.039, "water_sheet")
	for course in 2:
		for i in 12:
			var angle := (i + course * 0.5) * TAU / 12
			var at := Vector3(sin(angle) * 0.727, 0.111 + course * 0.219, cos(angle) * 0.727)
			if course == 1 and i == 8:
				kit.rock(frame, at, Vector3(0.312, 0.162, 0.304))
			else:
				kit.box(frame, at, Vector3(0.379, 0.214, 0.283), "stone_wall" if i % 3 else "stone",
					Vector3.UP * angle)
	kit.box(frame, Vector3(0, 0.477, 0.689), Vector3(0.802, 0.086, 0.5), "wood_warm")


func _windlass() -> void:
	for side: float in [-1, 1]:
		var post := Vector3(0.742 * side, 0.838, -0.089)
		kit.box(frame, post, Vector3(0.134, 1.313, 0.16), "wood_dark")
		kit.box(frame, post + Vector3.UP * 0.569, Vector3(0.186, 0.113, 0.202), "bronze")
		kit.box(frame, post - Vector3.UP * 0.321, Vector3(0.153, 0.095, 0.178), "iron")
	_axle = pivot(frame, Vector3(0, 1.317, -0.089))
	var laid := Vector3(0, 0, PI * 0.5)
	kit.drum(_axle, Vector3.ZERO, 0.103, 1.768, "wood_warm", laid)
	kit.drum(_axle, Vector3.ZERO, 0.199, 0.577, "wood_dark", laid)
	for i in 7:
		kit.band(_axle, Vector3((i - 3) * 0.059, 0, 0), 0.236, 0.043, "straw", laid)
	kit.box(_axle, Vector3(0.86, -0.117, 0), Vector3(0.07, 0.291, 0.077), "wood_dark")
	kit.drum(_axle, Vector3(0.91, -0.243, 0), 0.073, 0.158, "bronze", laid)
	_rope = pivot(frame)
	kit.strip(_rope, Vector3.ZERO, Vector3.UP, 0.028, "straw", true)


func _pail() -> void:
	_bucket = pivot(frame)
	kit.drum(_bucket, Vector3.UP * 0.164, 0.391, 0.327, "wood_warm")
	for y: float in [0.062, 0.273]:
		kit.band(_bucket, Vector3.UP * y, 0.421, 0.031, "iron")
	for x: float in [-0.156, 0.156]:
		kit.strip(_bucket, Vector3(x, 0.288, 0), Vector3(0, 0.435, 0), 0.029, "bronze", true)
	_water = pivot(_bucket, Vector3.UP * 0.334)
	var murky := site == "t2_black_well"
	kit.drum(_water, Vector3.ZERO, 0.326, 0.016, "cinder" if murky else "water_sheet")
	kit.band(_water, Vector3.UP * 0.008, 0.189, 0.019, "medicine" if murky else "water_foam")
	if site == "t2_book_well":
		_packet = pivot(_bucket, Vector3(0.0, 0.358, 0.013), Vector3(-0.32, -0.12, 0.11))
		kit.box(_packet, Vector3.ZERO, Vector3(0.263, 0.287, 0.098), "bamboo_book")
		kit.box(_packet, Vector3.ZERO, Vector3(0.281, 0.042, 0.114), "vermillion")
		kit.box(_packet, Vector3.ZERO, Vector3(0.04, 0.304, 0.116), "linen")
	for i in 5:
		var drop := pivot(frame)
		kit.bead(drop, Vector3.ZERO, Vector3(0.045, 0.087, 0.042), "water_foam")
		_drops.append(drop)


func pose(progress: float, _time: float) -> void:
	var lift := smoothstep(0.032, 0.6, progress)
	var swing := smoothstep(0.478, 0.871, progress)
	var rest := smoothstep(0.791, 1.0, progress)
	var at := Vector3(0.063 * sin(PI * swing), 0.043 + 0.657 * lift - 0.181 * rest, 0.688 * swing)
	_bucket.position = at
	_bucket.rotation.x = 0.119 * sin(swing * TAU)
	_axle.rotation.x = -6.97 * lift - 0.83 * swing + 0.631 * rest
	_water.visible = lift > 0.067
	if _packet:
		_packet.visible = progress > 0.17 and progress < 0.98
	var start := _axle.position + Vector3(0, 0, 0.106)
	var axis := _bucket.transform * (Vector3.UP * 0.435) - start
	var direction := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_rope.transform = Transform3D(direction.scaled_local(Vector3(1, axis.length(), 1)), start)
	for i in _drops.size():
		var fall := smoothstep(0.313 + i * 0.064, 0.567 + i * 0.064, progress)
		var drop := _drops[i]
		drop.visible = fall > 0.0 and fall < 1.0
		if drop.visible:
			drop.position = Vector3(0.167 * cos(i * 2.413), lerpf(at.y, 0.169, fall * fall), 0.089 * i)
