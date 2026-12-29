@tool
extends RefCounted
## 以实物尺寸拼装榫架、陶器和灯具。静态细部共享网格，不增加独立碰撞。
const Embers = preload("res://world/view3d/embers.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")

const COUNTER_TOP := 0.99

var _stock: Materials
var _shapes := {}
var _flames: Array[Node3D] = []
var _lanterns: Array[Node3D] = []


func _init(stock: Materials) -> void:
	_stock = stock


func animate(time: float) -> void:
	for i in _flames.size():
		var flame := _flames[i]
		if not flame.is_visible_in_tree():
			continue
		var phase := time * 10.0 + float(i) * 2.21
		flame.scale = Vector3(0.92 + cos(phase) * 0.13, 0.87 + sin(phase) * 0.17, 0.96)
		flame.rotation.z = 0.16 * sin(phase * 0.68)
	for i in _lanterns.size():
		var lamp := _lanterns[i]
		if lamp.is_visible_in_tree():
			lamp.rotation.z = sin(time * 1.65 + float(i) * 2.28) * 0.065


func lamp(parent: Node3D, hook: Vector3, size: float = 1.0) -> void:
	var root := _branch(parent, hook)
	root.scale = Vector3.ONE * size
	_lanterns.append(root)
	_round(root, Vector3.DOWN * 0.072, 0.015, 0.015, 0.144, "bronze")
	_round(root, Vector3.DOWN * 0.16, 0.16, 0.19, 0.055, "gold_trim")
	_round(root, Vector3.DOWN * 0.23, 0.165, 0.223, 0.095, "lantern_red")
	_round(root, Vector3.DOWN * 0.412, 0.224, 0.224, 0.28, "lantern_red")
	_round(root, Vector3.DOWN * 0.59, 0.223, 0.164, 0.10, "lantern_red")
	_round(root, Vector3.DOWN * 0.658, 0.174, 0.14, 0.055, "gold_trim")
	_round(root, Vector3.DOWN * 0.725, 0.032, 0.044, 0.092, "bronze")
	for i in range(-1, 2):
		_round(root, Vector3(i * 0.028, -0.87, 0), 0.025, 0.039, 0.21, "banner_red")


func window(parent: Node3D, middle: Vector3, width: float, height: float) -> void:
	var casing := _branch(parent, middle)
	_timber(casing, Vector3(width + 0.14, height + 0.1, 0.09), Vector3.ZERO, "carved")
	_timber(casing, Vector3(width, height, 0.075), Vector3(0, 0, 0.026), "window_glow")
	for side: float in [-1.0, 1.0]:
		_timber(casing, Vector3(width + 0.26, 0.075, 0.24), Vector3(0, side * (height * 0.5 + 0.06), 0.02), "wood_dark")
		_timber(casing, Vector3(0.085, height + 0.26, 0.15), Vector3(side * (width * 0.5 + 0.07), 0, 0), "carved")


func hall_wall(parent: Node3D, origin: Vector3, width: float, height: float) -> void:
	var wall := _branch(parent, origin)
	_timber(wall, Vector3(width, 0.71, 0.14), Vector3(0, 0.36, 0), "wood_dark")
	_timber(wall, Vector3(width, 0.105, 0.18), Vector3(0, 0.76, 0), "carved")
	_timber(wall, Vector3(width, 0.18, 0.24), Vector3(0, height - 0.15, 0), "wood_dark")
	var bays := maxi(2, roundi(width / 3.3))
	var span := width / bays
	for i in bays:
		var cx := (i + 0.5) * span - width * 0.5
		window(wall, Vector3(cx, height * 0.62, 0.055), span * 0.61, height * 0.47)
		_timber(wall, Vector3(span - 0.15, 0.22, 0.11), Vector3(cx, height - 0.32, 0.11), "cloud_lintel")
		if i + 1 < bays:
			pillar(wall, Vector3(cx + span * 0.5, 0, 0.12), height, 0.13)


## 切顶立柱可另指定同一基准下的石座层，收走上层木件后仍看得清门口。
func pillar(parent: Node3D, foot: Vector3, height: float, radius: float, foundation: Node3D = null) -> void:
	var base := _branch(parent, foot)
	var pedestal := foundation if foundation else parent
	_round(pedestal, foot + Vector3.UP * 0.13, radius * 1.32, radius * 1.66, 0.26, "stone_wall")
	_round(base, Vector3.UP * (height + 0.18) * 0.5, radius * 0.88, radius, height - 0.18, "carved")
	for y: float in [0.27, height * 0.31, height - 0.33]:
		_round(base, Vector3.UP * y, radius * 1.09, radius * 1.09, 0.047, "gold_trim")
	_timber(base, Vector3(radius * 3.0, 0.16, radius * 2.8), Vector3.UP * (height - 0.17), "wood_dark")
	_timber(base, Vector3(radius * 4.7, 0.12, radius * 3.1), Vector3.UP * (height - 0.05), "cloud_lintel")


func facade(parent: Node3D, front: Vector3, width: float, height: float, grand: bool) -> MeshInstance3D:
	var panel := _branch(parent, front)
	var door_h := minf(2.15, height * 0.83)
	var door_w := minf(width * 0.48, 2.15 if grand else 1.62)
	_timber(panel, Vector3(width, 0.18, 0.28), Vector3.UP * (height - 0.12), "wood_dark")
	var frame := _timber(panel, Vector3(door_w + 0.28, door_h + 0.14, 0.16),
		Vector3.UP * (door_h * 0.5), "wood_dark")
	for s: float in [-1, 1]:
		var x := door_w * s * 0.25
		_timber(panel, Vector3(door_w * 0.485, door_h, 0.10), Vector3(x, door_h * 0.5, 0.10), "carved")
		_timber(panel, Vector3(door_w * 0.37, door_h * 0.3, 0.035),
			Vector3(x, door_h * 0.75, 0.164), "window_glow")
		_timber(panel, Vector3(door_w * 0.40, 0.075, 0.05),
			Vector3(x, door_h * 0.51, 0.17), "gold_trim")
		_round(panel, Vector3(s * 0.11, door_h * 0.42, 0.18), 0.052, 0.052, 0.09, "bronze")
		if width >= 4.0:
			var side_w := (width - door_w) * 0.5
			var cx := s * (door_w + side_w) * 0.5
			window(panel, Vector3(cx, height * 0.52, 0.05), side_w * 0.58, height * 0.37)
			pillar(panel, Vector3(s * (door_w * 0.5 + 0.16), 0, 0.16), height, 0.115)
		if grand and width >= 4:
			lamp(panel, Vector3(s * (door_w * 0.5 + 0.39), height - 0.14, 0.36), 0.87)
	_timber(panel, Vector3(door_w + 0.35, 0.26, 0.22), Vector3(0, height - 0.16, 0.08), "cloud_lintel")
	return frame


## 切顶后只留镶铜低槛，门洞两侧仍能辨认墙根，也看得见紧挨前墙的宝箱。
func sill(parent: Node3D, base: Vector3, width: float) -> void:
	var wall := _branch(parent, base)
	_timber(wall, Vector3(width, 0.123, 0.265), Vector3.UP * 0.0615, "wood_dark")
	_timber(wall, Vector3(width, 0.051, 0.249), Vector3.UP * 0.148, "carved_red")
	_timber(wall, Vector3(width, 0.018, 0.041), Vector3(0, 0.177, 0.087), "bronze")
	var count := maxi(1, ceili(width / 1.28))
	for i in count:
		var p := Vector3(width * ((i + 0.5) / count - 0.5), 0.11, 0)
		_timber(wall, Vector3(0.045, 0.159, 0.275), p, "bronze")


func inn_table(parent: Node3D, floor_at: Vector3, kind: int) -> void:
	var table := _branch(parent, floor_at)
	_timber(table, Vector3(1.12, 0.10, 0.9), Vector3.UP * 0.615, "wood_warm")
	_timber(table, Vector3(1.04, 0.13, 0.85), Vector3.UP * 0.515, "carved")
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			_timber(table, Vector3(0.095, 0.53, 0.095), Vector3(sx * 0.44, 0.265, sz * 0.33), "wood_dark")
		_timber(table, Vector3(0.94, 0.05, 0.06), Vector3(0, 0.20, sx * 0.33), "wood_warm")
		var stool := Vector3(sx * 0.407, 0, 0)
		_round(table, stool + Vector3.UP * 0.16, 0.12, 0.14, 0.32, "wood_dark")
		_round(table, stool + Vector3.UP * 0.345, 0.146, 0.146, 0.07, "wood_warm")
	var top := Vector3.UP * 0.675
	_vessel(table, top + Vector3(0.22, 0, -0.16), 0.64 if kind == 1 else 0.75,
		"celadon" if kind != 2 else "pottery")
	for x: float in [-0.29, 0.31]:
		_bowl(table, top + Vector3(x, 0, 0.20), 0.11, "pottery")
	_bowl(table, top + Vector3(-0.20, 0, -0.07), 0.17, "grain")
	_timber(table, Vector3(0.04, 0.03, 0.38), Vector3(0.08, 0.69, 0.19), "bronze").rotation.y = 0.52


## 共享一整张案面，酒具、碗筷和两端横撑按实际蓝图长度排列。
func feast(parent: Node3D, base: Vector3, span: Vector2) -> Node3D:
	var table := _branch(parent, base)
	var w := span.x - 0.06
	var d := span.y - 0.05
	_timber(table, Vector3(w, 0.095, d), Vector3.UP * 0.665, "wood_warm")
	_timber(table, Vector3(w - 0.08, 0.16, d - 0.07), Vector3.UP * 0.55, "carved")
	for side: float in [-1.0, 1.0]:
		_timber(table, Vector3(w - 0.12, 0.034, 0.04), Vector3(0, 0.54, side * (d * 0.5 - 0.03)), "gold_trim")
		_timber(table, Vector3(w - 0.22, 0.07, 0.08), Vector3(0, 0.18, side * d * 0.32), "wood_dark")
		for support: float in [-0.46, 0.0, 0.46]:
			_timber(table, Vector3(0.11, 0.54, 0.12), Vector3(w * support, 0.27, side * d * 0.32), "wood_dark")
	var pairs := maxi(1, roundi(w / 1.2))
	for i in pairs:
		var x := ((i + 0.5) / pairs - 0.5) * w
		var top := Vector3(x, 0.714, 0)
		for side: float in [-1.0, 1.0]:
			_bowl(table, top + Vector3(0, 0, side * d * 0.34), 0.116, "pottery")
			for spread: float in [0.162, 0.2]:
				var at := top + Vector3(spread * side, 0.012, side * d * 0.31)
				_timber(table, Vector3(0.016, 0.019, 0.29), at, "bamboo").rotation.y = 0.25
		if i % 2 == 1:
			_vessel(table, top + Vector3(0.055, 0, 0), 0.77, "pottery")
		else:
			_bowl(table, top, 0.19, "grain" if i % 4 == 0 else "leaf")
	return table


func counter(parent: Node3D, origin: Vector3, span: float) -> void:
	var counter_top := _branch(parent, origin)
	_timber(counter_top, Vector3(span, 0.89, 0.68), Vector3.UP * 0.445, "wood_dark")
	_timber(counter_top, Vector3(span + 0.09, 0.1, 0.75), Vector3.UP * (COUNTER_TOP - 0.05), "wood_warm")
	_timber(counter_top, Vector3(span, 0.18, 0.045), Vector3(0, 0.63, 0.35), "cloud_lintel")
	_vessel(counter_top, Vector3(span * 0.28, COUNTER_TOP, -0.05), 0.77, "pottery")
	_vessel(counter_top, Vector3(span * 0.06, COUNTER_TOP, -0.09), 0.58, "celadon")
	for i in 3:
		_bowl(counter_top, Vector3(-span * 0.21, COUNTER_TOP + i * 0.05, -0.084), 0.16, "celadon")


func brazier(parent: Node3D, at: Vector3) -> void:
	var hearth := _branch(parent, at)
	_round(hearth, Vector3.UP * 0.12, 0.26, 0.37, 0.24, "stone_wall")
	_round(hearth, Vector3.UP * 0.32, 0.17, 0.23, 0.25, "bronze")
	_round(hearth, Vector3.UP * 0.51, 0.40, 0.2, 0.19, "bronze")
	_round(hearth, Vector3.UP * 0.62, 0.41, 0.41, 0.055, "gold_trim")
	for i in 4:
		var log := _timber(hearth, Vector3(0.64, 0.09, 0.1), Vector3.UP * (0.64 + 0.021 * i), "wood_dark")
		log.rotation.y = PI * 0.25 * i
	var fire := _branch(hearth, Vector3.UP * 0.65)
	_flames.append(fire)
	Embers.light(fire, Vector3.ZERO, 1.17)


func _vessel(parent: Node3D, start: Vector3, scale_factor: float, material: String) -> void:
	var jar := _branch(parent, start)
	jar.scale = Vector3.ONE * scale_factor
	_round(jar, Vector3.UP * 0.11, 0.23, 0.135, 0.22, material)
	_round(jar, Vector3.UP * 0.305, 0.17, 0.23, 0.17, material)
	_round(jar, Vector3.UP * 0.43, 0.108, 0.17, 0.08, material)
	_round(jar, Vector3.UP * 0.51, 0.128, 0.113, 0.09, material)
	_round(jar, Vector3.UP * 0.57, 0.124, 0.173, 0.06, "banner_red")
	_round(jar, Vector3.UP * 0.60, 0.07, 0.07, 0.03, "wood_dark")


func _bowl(parent: Node3D, base: Vector3, radius: float, contents: String) -> void:
	_round(parent, base + Vector3.UP * radius * 0.38, radius, radius * 0.53, radius * 0.74, "celadon")
	_round(parent, base + Vector3.UP * radius * 0.76, radius * 0.81, radius * 0.76, 0.02, contents)


func _branch(parent: Node3D, at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	return root


func _round(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, material: String) -> MeshInstance3D:
	var key := Vector4(top, bottom, height, 1)
	if not _shapes.has(key):
		var roll := CylinderMesh.new()
		roll.top_radius = top
		roll.bottom_radius = bottom
		roll.height = height
		roll.radial_segments = 12
		roll.rings = 1
		_shapes[key] = roll
	return _put(parent, _shapes[key], at, material)


func _timber(parent: Node3D, extent: Vector3, at: Vector3, material: String) -> MeshInstance3D:
	if not _shapes.has(extent):
		var plank := BoxMesh.new()
		plank.size = extent
		_shapes[extent] = plank
	return _put(parent, _shapes[extent], at, material)


func _put(parent: Node3D, mesh: Mesh, at: Vector3, key: String) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.material_override = _stock.material(key)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece
