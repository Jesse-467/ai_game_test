@tool
extends "res://world/view3d/contraptions/piece.gd"
## 黄巾西营的捆草和中营的马厩棚。火光单独交给环境层，模型只留下真实物件的变化。
var _straw: Node3D
var _ashes: Node3D
var _awning: Node3D
var _shelter: Node3D
var _tufts: Array[Node3D] = []


func model() -> Vector2:
	var stable := site == "t2_fire_middle"
	duration = 1.327 if stable else 1.084
	peak_height = 2.14 if stable else 1.59
	kit.film(frame, Vector3.UP * 0.009, Vector2(1.206, 1.084), "shadow_disc")
	_straw = pivot(frame)
	_ashes = pivot(frame)
	_residue()
	if stable:
		_stable()
	else:
		_stockpile()
	return Vector2.ONE


func _stockpile() -> void:
	# 前方半截木栅与营中原有的长栅呼应，柱脚均在草垛自身的实占内。
	for side: float in [-1, 1]:
		kit.drum(frame, Vector3(side * 0.386, 0.365, 0.397), 0.082, 0.729, "wood_dark")
		kit.band(frame, Vector3(side * 0.386, 0.624, 0.397), 0.109, 0.042, "grain")
	for h: float in [0.166, 0.409]:
		kit.box(frame, Vector3(0, h, 0.432), Vector3(0.944, 0.106, 0.088), "carved")
	for row in 3:
		var qty := 3 - row
		for j in qty:
			_sheaf((j - (qty - 1) * 0.5) * 0.342, 0.221 + row * 0.316, j + row)
	for j in 3:
		var x := (j - 1) * 0.27
		var tuft := pivot(_straw, Vector3(x, 0.932 - absf(x) * 0.6, -0.087))
		for i in 11:
			var foot := Vector3(0.105 * sin(2.443 * i), -0.097, 0.222 * cos(i * 1.708))
			var tip := foot + Vector3(-0.157 + sin(i * 1.805) * 0.127, 0.453 + 0.075 * (i % 3), -0.107)
			kit.strip(tuft, foot, tip, 0.029, "grain" if i % 3 else "straw")
		_tufts.append(tuft)


func _sheaf(x: float, y: float, seed_index: int) -> void:
	var hub := Vector3(x, y, -0.043 + 0.027 * sin(seed_index * 2.517))
	var axis := Vector3(PI * 0.5, 0, 0)
	kit.drum(_straw, hub, 0.391, 0.739, "straw", axis)
	kit.band(_straw, hub + Vector3.BACK * 0.371, 0.278, 0.036, "grain", axis)
	for z: float in [-0.228, 0.229]:
		kit.band(_straw, hub + Vector3.BACK * z, 0.437, 0.027, "wood_dark", axis)
	for i in 12:
		var a := i * TAU / 12.0
		var rim := hub + Vector3(cos(a), sin(a), 0) * 0.164
		var length := 0.39 + 0.032 * sin((i + seed_index) * 4.337)
		kit.strip(_straw, rim - Vector3.BACK * 0.356, rim + Vector3.BACK * length,
			0.038, "grain" if i % 4 else "straw", true)


func _stable() -> void:
	_shelter = pivot(frame)
	_awning = pivot(_shelter, Vector3.UP * 1.743)
	for side: float in [-1, 1]:
		for face: float in [-1, 1]:
			var foot := Vector3(side * 0.391, 0.0, face * 0.36)
			kit.drum(_shelter, foot + Vector3.UP * 0.862, 0.102, 1.721, "wood_dark")
			kit.band(_shelter, foot + Vector3.UP * 1.471, 0.139, 0.071, "grain")
			kit.drum(_ashes, foot + Vector3.UP * 0.255, 0.101, 0.513 + face * 0.156, "cinder")
		kit.box(_shelter, Vector3(0, 1.638, side * 0.35), Vector3(1.071, 0.102, 0.107), "carved")
		kit.box(_awning, Vector3(0, 0.115, side * 0.303), Vector3(1.391, 0.096, 0.724),
			"straw", Vector3(0.358 * side, 0, 0))
		for i in 14:
			var x := (i - 6.5) * 0.092
			kit.strip(_awning, Vector3(x, 0.273, 0.0),
				Vector3(x, -0.044 + sin(i * 4.0) * 0.043, side * 0.653), 0.061, "grain")
	kit.box(_awning, Vector3.UP * 0.296, Vector3(1.422, 0.058, 0.084), "wood_dark")
	kit.box(_shelter, Vector3(0, 0.604, 0.397), Vector3(0.851, 0.185, 0.147), "wood_warm")
	for x: float in [-0.176, 0.199]:
		kit.band(_shelter, Vector3(x, 0.533, 0.483), 0.157, 0.032, "bronze", Vector3(PI * 0.5, 0, 0))
	for i in 4:
		_sheaf(-0.178 if i % 2 else 0.178, 0.206 if i < 2 else 0.532, i)
	kit.box(_straw, Vector3(0, 0.798, 0), Vector3(0.729, 0.15, 0.681), "tent_canvas",
		Vector3(0, -0.07, 0.071))


func _residue() -> void:
	for i in 9:
		var x := (i % 3 - 1) * 0.298
		var z := (floorf(i / 3.0) - 1) * 0.272
		kit.rock(_ashes, Vector3(x, 0.107, z), Vector3(0.416, 0.219 + 0.104 * sin(i * 2.78), 0.396),
			"dark_ink" if i % 2 == 0 else "cinder")
		kit.strip(_ashes, Vector3(x - 0.082, 0.138, z), Vector3(x + 0.063, 0.254, z + 0.074),
			0.046, "cinder")
	for i in 18:
		var angle := i * 2.413
		var knot := Vector3(cos(angle) * 0.409, 0.029, sin(angle) * 0.41)
		kit.strip(frame, knot, knot + Vector3(0.101 * cos(i), 0.002, 0.092 * sin(i)), 0.022, "grain")


func pose(progress: float, _time: float) -> void:
	var loss := smoothstep(0.207, 0.882, progress)
	_straw.visible = loss < 0.98
	_straw.scale.y = maxf(0.02, 1.0 - loss)
	_ashes.visible = progress > 0.26
	for i in _tufts.size():
		_tufts[i].rotation.z = (0.62 + i * 0.13) * smoothstep(i * 0.086, 0.519, progress)
	if _shelter:
		var collapse := smoothstep(0.342, 0.841, progress)
		_shelter.visible = collapse < 0.993
		_shelter.scale.y = maxf(0.01, 1.0 - 0.834 * collapse)
		_awning.position.x = -0.109 * sin(PI * collapse)
		_awning.rotation.z = 0.214 * sin(PI * collapse)
