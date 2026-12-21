@tool
extends "res://world/view3d/contraptions/piece.gd"
## 原角色北侧的饰件。地环和断链随对白下落，演员、刀光与声音由导演调度。
const COUNT := 8

var _links: Array[Node3D] = []
var _clasps: Array[Node3D] = []


func model() -> Vector2:
	peak_height = 0.69
	duration = 0.826 if site == "t7_master" else 0.68
	for side: float in [-1.0, 1.0]:
		var base := Vector3(1.261 * side, 0.029, -0.171)
		kit.box(mechanism, base, Vector3(0.309, 0.058, 0.281), "iron")
		kit.band(mechanism, base + Vector3.UP * 0.093, 0.206, 0.046, "bronze", Vector3(PI * 0.5, 0, 0))
		for i in COUNT:
			var link := pivot(mechanism)
			kit.band(link, Vector3.ZERO, 0.249, 0.047, "iron" if i % 2 else "bronze")
			link.scale = Vector3(1.0, 1.0, 0.653)
			_links.append(link)
		var clasp := pivot(mechanism)
		kit.box(clasp, Vector3.ZERO, Vector3(0.144, 0.187, 0.091), "patina")
		kit.drum(clasp, Vector3(0, 0.047, 0.051), 0.063, 0.026, "bronze", Vector3(PI * 0.5, 0, 0))
		kit.box(clasp, Vector3(0, -0.034, 0.055), Vector3(0.024, 0.058, 0.01), "dark_ink")
		_clasps.append(clasp)
	return Vector2(3, 1)


func pose(progress: float, _time: float) -> void:
	if stage == Stage.SEALED:
		return
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var fall := smoothstep(0.058, 0.767 + 0.059 * i, progress)
		var hop := sin(PI * smoothstep(0.741 + i * 0.059, 0.947 + i * 0.053, progress))
		var clasp := _clasps[i]
		clasp.position = Vector3(side * (0.074 + 0.357 * fall),
			0.581 - 0.478 * fall + 0.056 * sin(fall * PI) + 0.045 * hop, 0.344 - 0.116 * fall)
		clasp.rotation = Vector3(-0.481 * fall, -0.201 * side * fall, side * 1.119 * fall)
		for link in COUNT:
			_set_link(_links[i * COUNT + link], side, link, progress)


func _set_link(link: Node3D, side: float, index: int, progress: float) -> void:
	var t := index / float(COUNT - 1)
	var released := smoothstep(0.276 * (1.0 - t), 0.962 - 0.188 * t, progress)
	var raised := Vector3(side * lerpf(1.21, 0.174, t),
		lerpf(0.131, 0.556, t) - 0.08 * sin(t * PI), lerpf(-0.143, 0.339, t))
	var spent := Vector3(side * lerpf(1.219, 0.525, t),
		0.052 + 0.056 * (1.0 - t) + (index % 2) * 0.023,
		lerpf(-0.139, 0.223, t) + 0.096 * sin(index * 2.056 + side))
	link.position = raised.lerp(spent, released)
	link.rotation = Vector3((1.112 if index % 2 else 0.178) * (1.0 - 0.432 * released),
		side * (0.425 + released * 0.649 * sin(index * 1.962)), -0.334 * side * (1.0 - released))
