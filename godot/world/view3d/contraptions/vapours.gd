@tool
extends "res://world/view3d/contraptions/piece.gd"
## 东壕陶罐和洛阳药池。薄烟自行消散，池水始终由 Terrain3D 持有。
var _lid: Node3D
var _sheen: Node3D
var _wave: Node3D
var _wisps: Array[Node3D] = []
var _bubbles: Array[Node3D] = []


func model() -> Vector2:
	cycles = true
	if site == "t3_smoke_vessel":
		peak_height = 1.99
		_vessel()
		return Vector2.ONE
	peak_height = 1.72
	_pool()
	return Vector2(4, 4)


func _vessel() -> void:
	duration = 1.03
	kit.drum(frame, Vector3.UP * 0.069, 0.508, 0.138, "pottery")
	kit.bead(frame, Vector3.UP * 0.416, Vector3(0.787, 0.789, 0.787), "pottery")
	kit.band(frame, Vector3.UP * 0.399, 0.842, 0.052, "wood_warm")
	kit.band(frame, Vector3.UP * 0.46, 0.827, 0.026, "bronze")
	kit.drum(frame, Vector3.UP * 0.735, 0.452, 0.169, "pottery")
	kit.drum(frame, Vector3.UP * 0.816, 0.361, 0.022, "cinder")
	kit.band(frame, Vector3.UP * 0.825, 0.495, 0.039, "bronze")
	_lid = pivot(frame)
	kit.drum(_lid, Vector3.ZERO, 0.494, 0.085, "wood_dark")
	kit.drum(_lid, Vector3.UP * 0.049, 0.399, 0.032, "bronze")
	kit.band(_lid, Vector3.UP * 0.071, 0.166, 0.038, "patina", Vector3(PI * 0.5, 0, 0))
	for i in 5:
		_smoke(mechanism, "smoke")


func _pool() -> void:
	duration = 1.561
	# 蓝图落点取水下地面。浮沫与原水面复用同一高度基准。
	var surface := pivot(mechanism, Vector3.UP * (Space.WATER_LEVEL - position.y + 0.019))
	_sheen = pivot(surface)
	kit.film(_sheen, Vector3.ZERO, Vector2(3.934, 3.927), "medicine")
	_wave = pivot(surface, Vector3.UP * 0.03)
	kit.band(_wave, Vector3.ZERO, 1.0, 0.016, "foam")
	for i in 4:
		var side := -1.0 if i % 2 else 1.0
		var sz := -1.0 if i < 2 else 1.0
		var origin := Vector3(side * 1.788, 0, sz * 1.745)
		kit.drum(surface, origin - Vector3.UP * 0.009, 0.33, 0.463, "stone_wall")
		kit.drum(surface, origin + Vector3.UP * 0.233, 0.352, 0.06, "bronze")
		kit.drum(surface, origin + Vector3.UP * 0.267, 0.189, 0.021, "cinder")
	for i in 9:
		_smoke(surface, "haze")
		var fizz := pivot(surface)
		kit.band(fizz, Vector3.ZERO, 0.239, 0.029, "foam")
		_bubbles.append(fizz)


func _smoke(source: Node3D, color: String) -> void:
	var puff := pivot(source)
	kit.bead(puff, Vector3.ZERO, Vector3(0.299, 0.237, 0.277), color)
	_wisps.append(puff)


func pose(progress: float, time: float) -> void:
	if _lid:
		var sealed := smoothstep(0.0, 0.471, progress)
		_lid.position = Vector3(-0.192, 0.996, -0.023).lerp(Vector3.UP * 0.884, sealed)
		_lid.rotation.z = 0.413 * (1.0 - sealed)
		if stage != Stage.SEALED:
			_smoulder(progress, time)
	elif stage != Stage.SEALED:
		_quench(progress, time)


func _smoulder(progress: float, time: float) -> void:
	var smoke := 1.0 - smoothstep(0.297, 1.0, progress)
	for i in _wisps.size():
		var puff := _wisps[i]
		puff.visible = smoke > 0.016 and stage != Stage.STILL
		if not puff.visible:
			continue
		var age := fposmod(time * 0.724 + i * 0.2, 1.0)
		var swell := sin(age * PI) * (0.54 + age * 0.57) * smoke
		puff.scale = Vector3.ONE * maxf(0.018, swell)
		puff.position = Vector3(0.127 + age * 0.084 + sin(time * 2.1 + age * 4.5) * 0.069,
			0.833 + age * 0.769 + 0.325 * (1.0 - smoke), cos(age * TAU) * 0.08)


func _quench(progress: float, time: float) -> void:
	var liquid := 1.0 - smoothstep(0.032, 0.908, progress)
	_sheen.visible = liquid > 0.025
	if _sheen.visible:
		_sheen.scale = Vector3(liquid, 1, liquid)
	_wave.visible = stage == Stage.PLAYING and progress < 0.781
	if _wave.visible:
		_wave.scale = Vector3.ONE * (0.05 + 3.941 * smoothstep(0, 0.81, progress))
	for i in _wisps.size():
		var puff := _wisps[i]
		var fizz := _bubbles[i]
		puff.visible = progress < 0.973 and stage != Stage.STILL
		fizz.visible = progress < 0.571 and stage != Stage.STILL
		if not puff.visible:
			continue
		var age := fposmod(time * 0.43 + i * 0.11, 1.0)
		var angle := i * 2.4
		var at := Vector3(cos(angle), 0, sin(angle)) * (0.43 + 0.512 * (i % 3))
		fizz.position = at + Vector3.UP * 0.021
		fizz.scale = Vector3.ONE * maxf(0.015, sin(PI * fposmod(2.0 * age, 1.0)) * liquid)
		puff.position = at + Vector3(0.191 * sin(time * 1.38 + i), 0.09 + age * 0.729 + progress * 0.452, 0)
		var swell := sin(age * PI) * (1.0 - smoothstep(0.133, 0.98, progress))
		puff.scale = Vector3(2.07, 1.34, 1.5) * maxf(0.012, swell)
