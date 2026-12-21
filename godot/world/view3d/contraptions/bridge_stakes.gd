@tool
extends "res://world/view3d/contraptions/piece.gd"
## 陈留西岸旧鹿角。木影与铁蒺藜都留在原有四格占地以内。
var _pairs: Array[Node3D] = []
var _stars: Array[Node3D] = []
var _caps: Array[Node3D] = []
var _powder: Array[Node3D] = []


func model() -> Vector2:
	duration = 0.96
	peak_height = 1.33
	kit.box(frame, Vector3(0, 0.19, -0.07), Vector3(3.88, 0.21, 0.27), "wood_dark")
	kit.box(frame, Vector3(0, 0.31, -0.11), Vector3(3.67, 0.077, 0.16), "wood_warm")
	for i in 4:
		_old_timber((i - 1.5) * 0.87, i)
	for i in 6:
		_iron_flower(i)
	for i in 10:
		var fleck := pivot(mechanism)
		kit.rock(fleck, Vector3.ZERO, Vector3(0.067, 0.036, 0.048), "snow_coping")
		_powder.append(fleck)
	return Vector2(4, 1)


func _old_timber(x: float, index: int) -> void:
	kit.box(frame, Vector3(x, 0.068, -0.108), Vector3(0.29, 0.135, 0.74), "wood_dark")
	kit.box(frame, Vector3(x, 0.194, -0.075), Vector3(0.118, 0.273, 0.358), "iron")
	kit.drum(frame, Vector3(x, 0.206, 0.117), 0.118, 0.044, "bronze", Vector3(PI * 0.5, 0, 0))
	for side: float in [-1, 1]:
		var timber := pivot(frame, Vector3(x, 0.271, -0.099 + side * 0.084))
		var length := 0.802 + 0.044 * (index % 3)
		kit.drum(timber, Vector3.UP * (length * 0.5), 0.111, length,
			"wood_dark" if side < 0 else "wood_warm")
		kit.drum(timber, Vector3.UP * (length + 0.006), 0.101, 0.018, "carved")
		kit.band(timber, Vector3.UP * (length * 0.71), 0.137, 0.049,
			"vermillion" if index % 2 == 0 and side > 0 else "iron")
		kit.band(timber, Vector3.UP * (length * 0.27), 0.133, 0.022, "grain")
		_pairs.append(timber)
		var cap := pivot(timber, Vector3(0, length, 0))
		kit.rock(cap, Vector3(0, 0.017, 0), Vector3(0.188, 0.076, 0.163), "snow_coping")
		_caps.append(cap)
	for j in 3:
		var base := Vector3(x + (j - 1) * 0.3, 0.052, -0.19 - 0.067 * (j % 2))
		kit.rock(frame, base, Vector3(0.58, 0.136, 0.409), "snow_coping")


func _iron_flower(index: int) -> void:
	var star := pivot(mechanism)
	for angle: float in [0.0, 1.047, -1.047]:
		kit.box(star, Vector3.ZERO, Vector3(0.056, 0.213, 0.061), "iron", Vector3(0.16, 0, angle))
	kit.bead(star, Vector3.ZERO, Vector3.ONE * 0.108, "patina")
	kit.bead(star, Vector3(0.034, 0.041, 0.046), Vector3.ONE * 0.038, "linen")
	star.rotation.y = index * 1.322
	_stars.append(star)


func pose(progress: float, _time: float) -> void:
	for i in _pairs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var start := floorf(i * 0.5) * 0.105
		var t := smoothstep(start, start + 0.49, progress)
		var seat := sin(PI * smoothstep(start + 0.43, start + 0.65, progress))
		_pairs[i].rotation = Vector3(side * 0.175, 0, side * (lerpf(0.718, 0.283, t) - 0.059 * seat))
		var melt := smoothstep(start + 0.06, start + 0.41, progress)
		_caps[i].visible = melt < 1.0
		_caps[i].scale = Vector3.ONE * maxf(0.01, 1.0 - melt)
	_scatter(progress)


func _scatter(progress: float) -> void:
	for i in _stars.size():
		var onset := 0.297 + 0.061 * i
		var t := smoothstep(onset, onset + 0.37, progress)
		var star := _stars[i]
		star.visible = t > 0.03
		var bounce := sin(PI * t)
		star.rotation.z = t * (2.8 + i * 0.21)
		star.position = Vector3((i - 2.5) * 0.656, 0.102 + 0.214 * bounce,
			0.113 + (0.194 + 0.037 * (i % 2)) * t)
	for i in _powder.size():
		var t := smoothstep(0.116 + i * 0.034, 0.587 + i * 0.039, progress)
		var fleck := _powder[i]
		fleck.visible = t > 0.0 and t < 1.0
		if fleck.visible:
			var start := 0.72 + 0.09 * (i % 3)
			fleck.position = Vector3((i - 4.5) * 0.359 + 0.053 * sin(i) * t,
				0.053 + start * (1.0 - t * t), 0.037 + t * 0.279)
			fleck.rotation.x = t * 3.8
