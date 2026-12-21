@tool
extends "res://world/view3d/contraptions/piece.gd"
## 医棚东侧挪梁与北宫密道翻板。玩家通行范围始终由世界层管理。
var _timber: Array[Node3D] = []
var _slab: Node3D
var _bank := -1.0
var _east := 1.0


func model() -> Vector2:
	if site == "t6_hidden_path":
		peak_height = 1.05
		_paving()
		return Vector2.ONE
	peak_height = 1.16
	_beams()
	return Vector2(4, 2)


func _beams() -> void:
	duration = 0.797
	var edge := passage.position.x * 4.0 if passage.has_area() else 0.0
	_bank = (-2.0 + edge) * 0.5
	_east = (2.0 + edge) * 0.5
	var length := minf(edge + 2.0, 2.0 - edge) * 0.898
	for i in 10:
		var x := _bank + ((i % 5) - 2) * length * 0.18
		var z := -0.484 if i < 5 else 0.484
		kit.rock(frame, Vector3(x, 0.093, z), Vector3(0.518, 0.236 + (i % 3) * 0.089, 0.795),
			"stone_wall" if i % 3 else "cinder")
	for i in 2:
		var post := pivot(frame)
		kit.box(post, Vector3.ZERO, Vector3(length, 0.317, 0.32), "wood_dark")
		var side := 1.0 if i == 0 else -1.0
		var fracture := length * 0.495 * side
		for j in 3:
			var pale := Vector3(fracture, 0.032 * (j - 1), (j - 1) * 0.088)
			kit.box(post, pale, Vector3(0.109 + 0.03 * j, 0.152, 0.061), "wood_warm",
				Vector3(0, 0.047, (j - 1) * 0.089))
		for x: float in [-0.4, 0.282]:
			kit.box(post, Vector3(x * length * side, 0, 0), Vector3(0.109, 0.343, 0.344), "iron")
		kit.box(post, Vector3(-0.108, 0.147, 0), Vector3(length * 0.523, 0.039, 0.287), "cinder")
		_timber.append(post)


func _paving() -> void:
	duration = 0.917
	# 查到拖痕前不给石面加标识。暗纹刻在板底，只有翻过来才能看到。
	kit.box(mechanism, Vector3.UP * 0.01, Vector3(0.977, 0.019, 0.972), "dark_ink")
	_slab = pivot(mechanism)
	kit.box(_slab, Vector3.ZERO, Vector3(0.92, 0.031, 0.916), "stone")
	for offset: float in [-0.116, 0.116]:
		kit.strip(_slab, Vector3(-0.425, -0.016, offset), Vector3(-0.132, -0.016, offset),
			0.023, "iron")
		kit.strip(_slab, Vector3(0.132, -0.016, offset), Vector3(0.425, -0.016, offset),
			0.023, "iron")
		kit.strip(_slab, Vector3(0, -0.016, 0.269 * signf(offset)),
			Vector3(offset * 1.853, -0.016, 0), 0.027, "bronze")
		kit.strip(_slab, Vector3(0, -0.016, 0.269 * signf(offset)),
			Vector3(-offset * 1.853, -0.016, 0), 0.027, "bronze")
	kit.band(_slab, Vector3.DOWN * 0.018, 0.187, 0.021, "patina")


func pose(progress: float, _time: float) -> void:
	if _slab:
		var flip := smoothstep(0.052, 0.898, progress)
		_slab.rotation.x = PI * flip
		_slab.position.y = 0.041 + 0.495 * sin(flip * PI)
		return
	var lifted := smoothstep(0.0, 0.199, progress)
	var first := smoothstep(0.0, 0.577, progress)
	var second := smoothstep(0.063, 0.502, progress)
	var settle := smoothstep(0.498, 0.925, progress)
	_timber[0].position = Vector3(_bank, 0.376 + 0.064 * sin(first * PI), lerpf(-0.028, -0.42, first))
	_timber[0].rotation = Vector3(0.163 * first, 0.093 * (1.0 - first), 0.112 * (1.0 - first))
	_timber[1].position = Vector3(lerpf(_east, _bank, second), 0.286 + 0.511 * lifted - 0.392 * settle,
		lerpf(-0.079, 0.381, second))
	_timber[1].rotation = Vector3(0, 0.072 * (1.0 - second), -0.118 + 0.208 * sin(progress * PI))
