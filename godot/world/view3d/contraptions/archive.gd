@tool
extends "res://world/view3d/contraptions/piece.gd"
## 东观余卷。灰烬中的架脚与搬走的简牍分层，取走后留下空案。
var _packet: Node3D
var _cover: Array[Node3D] = []
var _ties: Node3D
var _flames: Array[Node3D] = []


func model() -> Vector2:
	peak_height = 1.49
	duration = 1.418
	cycles = true
	_damaged_shelves()
	_scrolls()
	_sparks()
	return Vector2(5, 2)


func _damaged_shelves() -> void:
	kit.box(frame, Vector3(0, 0.189, -0.12), Vector3(3.922, 0.378, 1.415), "wood_dark")
	kit.box(frame, Vector3(0, 0.415, -0.12), Vector3(4.112, 0.088, 1.535), "wood_warm")
	for side: float in [-1, 1]:
		var outer := 2.182 * side
		for i in 4:
			kit.rock(frame, Vector3(outer, 0.166, (i - 1.5) * 0.442),
				Vector3(0.582, 0.35 + i % 2 * 0.124, 0.481), "stone_wall")
		kit.box(frame, Vector3(outer * 0.834, 0.681, -0.719),
			Vector3(0.18, 1.338, 0.211), "cinder")
		kit.box(frame, Vector3(side * 1.274, 1.019, -0.73), Vector3(1.368, 0.145, 0.26), "wood_dark",
			Vector3(0, 0, 0.178 * side))
		kit.box(frame, Vector3(1.63 * side, 0.494, 0.309), Vector3(0.548, 0.112, 0.396), "cinder")
	for i in 8:
		kit.rock(frame, Vector3((i - 3.5) * 0.494, 0.099, 0.671),
			Vector3(0.532, 0.268 + i % 3 * 0.098, 0.563), "cinder" if i % 2 else "stone")


func _scrolls() -> void:
	_packet = pivot(frame)
	kit.box(_packet, Vector3.UP * 0.013, Vector3(1.382, 0.028, 0.827), "tent_canvas")
	for row in 3:
		for i in (7 - row):
			var at := Vector3((i - 3 + row * 0.5) * 0.174, 0.125 + row * 0.153, sin(i) * 0.036)
			var roll := pivot(_packet, at, Vector3(PI * 0.5, 0, 0))
			kit.drum(roll, Vector3.ZERO, 0.17, 0.716, "linen" if (i + row) % 3 else "straw")
			kit.drum(roll, Vector3.UP * 0.362, 0.1, 0.053, "wood_dark")
			kit.band(roll, Vector3.UP * 0.227, 0.197, 0.037, "banner_red" if i % 3 else "bronze")
	for side: float in [-1, 1]:
		var flap := pivot(_packet, Vector3(0.673 * side, 0.025, 0))
		kit.box(flap, Vector3(0.273 * side, 0, 0), Vector3(0.565, 0.036, 0.827), "tent_canvas")
		kit.box(flap, Vector3(0.497 * side, 0, 0), Vector3(0.043, 0.045, 0.833), "patina")
		_cover.append(flap)
	_ties = pivot(_packet, Vector3.UP * 0.531)
	kit.box(_ties, Vector3.ZERO, Vector3(1.329, 0.039, 0.821), "tent_canvas")
	for x: float in [-0.261, 0.261]:
		kit.box(_ties, Vector3(x, 0.033, 0), Vector3(0.054, 0.039, 0.841), "banner_red")
		kit.box(_ties, Vector3(x, -0.249, 0.407), Vector3(0.054, 0.528, 0.039), "banner_red")


func _sparks() -> void:
	for i in 6:
		var x := (1.348 + 0.177 * (i % 3)) * (-1.0 if i < 3 else 1.0)
		var flame := pivot(mechanism, Vector3(x, 0.457, -0.412 + sin(i * 1.866) * 0.18))
		kit.box(flame, Vector3.UP * 0.166, Vector3(0.183, 0.35, 0.224), "ember", Vector3(0.12, 0, -0.11))
		kit.box(flame, Vector3(0, 0.263, 0.062), Vector3(0.109, 0.44, 0.133), "fire_core",
			Vector3(-0.15, 0, 0.192))
		_flames.append(flame)


func pose(progress: float, time: float) -> void:
	var fold := smoothstep(0.019, 0.372, progress)
	var tie := smoothstep(0.279, 0.557, progress)
	var lift := smoothstep(0.551, 0.925, progress)
	var vanish := smoothstep(0.751, 0.946, progress)
	_packet.visible = vanish < 0.992
	_packet.position = Vector3(-0.426 * lift, 0.461 + 0.409 * sin(lift * PI), 0.11 + 0.354 * lift)
	_packet.rotation.y = -0.101 * lift
	_packet.scale = Vector3.ONE * maxf(0.015, 1.0 - vanish)
	_cover[0].rotation.z = -PI * 0.485 * fold
	_cover[1].rotation.z = PI * 0.485 * fold
	_ties.visible = tie > 0.008
	_ties.scale.x = maxf(0.018, tie)
	for i in _flames.size():
		var glow := _flames[i]
		glow.visible = progress < 0.61 and stage != Stage.STILL
		if glow.visible:
			var flicker := 0.715 + 0.264 * sin(i * 1.927 + time * 8.879) + 0.149 * sin(i + time * 13.516)
			glow.scale.y = maxf(0.01, flicker * (1.0 - smoothstep(0.099, 0.612, progress)))
