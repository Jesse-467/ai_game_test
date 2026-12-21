@tool
extends "res://world/view3d/contraptions/piece.gd"
## 陈留东岸。火光是随剧情首拍移动的一点像素亮色，终点止于桥肩。
## 水面、桥板和栏柱属于 Bridge3D，这里不持有它们，也不写世界标记。
const SEGMENTS := 14
const LINE_LIFT := 0.036
const Road = preload("res://direction/shots/road.gd")
const CUE := Road.BLAST
const FLASH_TIME := Road.IGNITION * 0.001
const FADE_TIME := 0.066
var _path := PackedVector3Array()
var _handle: Node3D
var _end: Node3D
var _coal: Node3D
var _spark: Node3D
var _fragments: Array[Node3D] = []
var _cord: Array[Node3D] = []
var _light: OmniLight3D


func assemble(source: District, feature: Dictionary, state_key: String, stock: Workshop) -> void:
	# 只在装配时读取地面。断桥后无需重采样，不计算已经落水的桥板位置。
	var anchor := Grid.bounds(feature.area).get_center()
	var base := Space.to_3d(anchor, Space.ground_y(source, anchor))
	var deck: Rect2i = source.grounds.deck
	var gap: Rect2i = source.grounds.breakaway
	var start := Grid.middle(source.point("t5_fuse"))
	var rail := Vector2(gap.end.x + 0.061, deck.position.y + 0.11) * Grid.TILE
	var bend := Vector2(start.x - Grid.TILE * 0.542, rail.y + Grid.TILE * 0.142)
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		var p := start.lerp(bend, t).lerp(bend.lerp(rail, t), t)
		var tip := smoothstep(0.76, 1.0, t)
		var lift := LINE_LIFT + 0.277 * tip
		_path.append(Space.to_3d(p, Space.ground_y(source, p) + lift) - base)
	super.assemble(source, feature, state_key, stock)


func model() -> Vector2:
	duration = FLASH_TIME + FADE_TIME
	peak_height = 0.893
	_shore()
	_lead()
	_glint()
	return bounds.size / float(Grid.TILE)


func _shore() -> void:
	# 路人可以从旁踏过，未收兵时这里只是落雪盖住的旧缆圈。
	var roost := pivot(frame, _path[0])
	for i in 4:
		kit.band(roost, Vector3(0.014 * i, 0.014 * i, 0.012 * sin(i * 3.3)),
			0.663 - 0.092 * i, 0.047, "grain" if i % 2 else "wood_dark")
	for i in 4:
		var at := Vector3(0.287 * cos(i * 2.547), 0.021, 0.271 * sin(i * 2.547))
		kit.rock(roost, at, Vector3(0.206, 0.074, 0.215), "snow_coping")
	_handle = pivot(mechanism, _path[0])
	kit.box(_handle, Vector3.ZERO, Vector3(0.475, 0.071, 0.089), "carved")
	for side: float in [-1, 1]:
		kit.band(_handle, Vector3.RIGHT * (0.166 * side), 0.133, 0.037,
			"bronze", Vector3(0, 0, PI * 0.5))
	_coal = pivot(mechanism, _path[0])
	for i in 5:
		var mark := Vector3(0.117 * sin(i * 2.371), 0.014, 0.127 * cos(i * 2.371))
		kit.rock(_coal, mark, Vector3(0.123, 0.066, 0.087), "cinder")


func _lead() -> void:
	for i in SEGMENTS:
		var span := pivot(mechanism, _path[i])
		kit.strip(span, Vector3.ZERO, _path[i + 1] - _path[i], 0.043, "grain", true)
		_cord.append(span)
	_end = pivot(mechanism, _path[-1])
	kit.band(_end, Vector3.ZERO, 0.133, 0.023, "bronze", Vector3(PI * 0.5, 0, 0))


func _glint() -> void:
	_spark = pivot(mechanism)
	kit.bead(_spark, Vector3.ZERO, Vector3(0.208, 0.171, 0.175), "ember")
	kit.bead(_spark, Vector3(0.017, 0.074, 0.058), Vector3.ONE * 0.129, "fire_core")
	for angle: float in [-0.61, 0.92]:
		kit.box(_spark, Vector3(0, 0.076, 0.094), Vector3(0.044, 0.389, 0.043), "gleam", Vector3(0, 0, angle))
	for i in 5:
		var fleck := pivot(mechanism)
		kit.box(fleck, Vector3.ZERO, Vector3(0.026, 0.106, 0.033),
			"fire_core" if i % 2 else "gleam", Vector3(0, 0, 0.36 + 0.184 * i))
		_fragments.append(fleck)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffae5b")
	_light.omni_range = 1.62
	_light.shadow_enabled = false
	_spark.add_child(_light)


func pose(progress: float, _time: float) -> void:
	var pulling := smoothstep(0.0, 0.213, progress)
	var drop := smoothstep(0.199, 0.528, progress)
	var tug := 0.117 * pulling - 0.089 * drop
	_handle.position = _path[0] + Vector3(tug, 0.093 + 0.106 * pulling - 0.149 * drop, tug * 1.46)
	_handle.rotation.z = 0.139 * (pulling - drop)
	_handle.rotation.y = 0.233 - 0.749 * pulling
	_coal.visible = progress > 0.23
	var meeting := FLASH_TIME / duration
	var travel := smoothstep(0.092, meeting, progress)
	var step := travel * SEGMENTS
	for i in _cord.size():
		_cord[i].visible = step < i + 1
	_end.visible = travel < 1.0
	var shine := smoothstep(0.021, 0.126, progress) * (1.0 - smoothstep(meeting, 1.0, progress))
	_spark.visible = stage == Stage.PLAYING and shine > 0.012
	if not _spark.visible:
		for fleck in _fragments:
			fleck.hide()
		return
	var index := mini(SEGMENTS - 1, floori(step))
	var at := _path[index].lerp(_path[index + 1], step - index) + Vector3.UP * 0.06
	_spark.position = at
	_spark.scale = Vector3.ONE * (0.885 + 0.108 * cos(progress * 31.0)) * shine
	_light.light_energy = (0.617 + 0.121 * sin(progress * 42.0)) * shine
	_scatter(at, progress, shine)


func _scatter(at: Vector3, progress: float, shine: float) -> void:
	for i in _fragments.size():
		var age := fposmod(progress * 3.85 + i * 0.221, 1.0)
		var fleck := _fragments[i]
		fleck.show()
		fleck.position = at + Vector3(0.052 + age * (0.109 + 0.124 * sin(i)),
			age * (0.242 + 0.08 * (i % 3)), 0.046 + 0.138 * age * cos(i))
		fleck.scale = Vector3.ONE * maxf(0.01, sin(PI * age) * shine)
