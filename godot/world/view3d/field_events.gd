@tool
extends Node3D
## 营地机关由章节旗标驱动。交互位置只从地区施工图读取，重访时恢复最终阶段。
const Cascade = preload("res://world/view3d/cascade.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")

var _materials: Materials
var _doors: Array[Dictionary] = []
var _settled := false
var _falls: Array[Cascade] = []
var _ripples: Array[Node3D] = []


func build(district: District, materials: Materials) -> void:
	_materials = materials
	for gate in district.gates:
		_door(gate)
	for feature in district.landmarks:
		if feature.kind == "river_dip":
			_shallows(feature.area, feature.site)
	for area in district.cascades:
		var sheet := Cascade.new()
		add_child(sheet)
		sheet.build(area, materials)
		_falls.append(sheet)


func refresh(flags: Dictionary) -> void:
	for door in _doors:
		door.open = flags.get(door.flag, false)
		if not _settled:
			door.progress = 1.0 if door.open else 0.0
			_pose_door(door)
	_settled = true


func advance(delta: float, hero: Vector2, time: float) -> void:
	for door in _doors:
		var target := 1.0 if door.open else 0.0
		if not is_equal_approx(door.progress, target):
			door.progress = move_toward(door.progress, target, delta * 2.8)
			_pose_door(door)
	for sheet in _falls:
		sheet.follow(hero, delta)
	for i in _ripples.size():
		var t := fposmod(time * 0.46 + i * 0.5, 1.0)
		var radius := 0.223 + t * 0.725
		_ripples[i].scale = Vector3(radius, 1.0, radius)
		_ripples[i].visible = t < 0.98


## 饮马处的水纹在真实水面，岸边操作点保持干燥。脚下不再摆一口陶缸。
func _shallows(area: Rect2i, site: String) -> void:
	var ford := Node3D.new()
	ford.position = Space.rect_center(area, Space.WATER_LEVEL)
	ford.set_meta(&"site", site)
	add_child(ford)
	var kit := Workshop.new(_materials)
	for i in 2:
		var wave := Node3D.new()
		ford.add_child(wave)
		kit.band(wave, Vector3(0, 0.015 + i * 0.008, 0.012), 0.984, 0.011, "water_foam")
		_ripples.append(wave)
	for side: float in [-1.0, 1.0]:
		for n in 4:
			var root := Vector3(side * (0.346 + n * 0.041), 0.0, 0.361 - n * 0.054)
			var tip := root + Vector3(side * (0.185 - n * 0.071), 0.276 + n * 0.119, -n * 0.023)
			kit.strip(ford, root, tip, 0.021, "bamboo", true)
			if n % 2:
				kit.bead(ford, tip, Vector3(0.057, 0.134, 0.052), "grain")
		kit.rock(ford, Vector3(side * 0.382, -0.054, 0.372), Vector3(0.271, 0.214, 0.237), "stone_coping")
	kit.flush()


func _door(gate: Dictionary) -> void:
	var area: Rect2i = gate.area
	var center := Space.rect_center(area)
	var unit := Node3D.new()
	unit.position = center
	unit.set_meta(&"curtain", true)
	add_child(unit)
	if gate.has("site"):
		unit.set_meta(&"site", gate.site)
	if gate.get("style", "") == "wicket":
		_wicket(unit, area, gate.flag)
		return
	var panel := Node3D.new()
	unit.add_child(panel)
	var width := float(maxi(area.size.x, area.size.y))
	var sideways := area.size.y > area.size.x
	panel.rotation.y = PI * 0.5 if sideways else 0.0
	_make(panel, Vector3(width, 2.65, 0.3), Vector3.UP * 1.325, "wood_dark")
	for i in int(width):
		var x := i + 0.5 - width * 0.5
		_make(panel, Vector3(0.94, 2.5, 0.34), Vector3(x, 1.32, 0.0), "wood_warm")
		for row in 3:
			_make(panel, Vector3(0.12, 0.12, 0.12), Vector3(x, 0.67 + row * 0.63, 0.19), "gold_trim")
	var lintel := _make(unit, Vector3(width + 0.6, 0.28, 0.5), Vector3.UP * 2.74, "wood_dark")
	lintel.rotation.y = panel.rotation.y
	_doors.append({"panel": panel, "flag": gate.flag, "open": false, "progress": 0.0})


func _wicket(unit: Node3D, area: Rect2i, flag: String) -> void:
	var stock := Workshop.new(_materials)
	var width := float(area.size.x) * 0.5
	var gates: Array[Node3D] = []
	for side: float in [-1, 1]:
		var gate := Node3D.new()
		unit.add_child(gate)
		gates.append(gate)
		for i in 9:
			var tall := 1.06 + 0.12 * sin(i * 3.85)
			var at := Vector3(width * side * (i + 0.5) / 9.0, tall * 0.5, 0.0)
			stock.drum(gate, at, 0.118, tall, "wood_warm" if i % 3 else "wood_dark")
		for height in [0.31, 0.76]:
			stock.box(gate, Vector3(width * side * 0.5, height, 0.064), Vector3(width, 0.082, 0.074), "carved")
		stock.strip(gate, Vector3(width * side * 0.11, 0.32, 0.092),
			Vector3(width * side * 0.88, 0.78, 0.092), 0.072, "bamboo")
		stock.band(gate, Vector3(0.13 * side, 0.67, 0.152), 0.145, 0.025, "bronze", Vector3(PI * 0.5, 0, 0))
	stock.flush()
	_doors.append({"panels": gates, "flag": flag, "width": width, "open": false, "progress": 0.0})


static func _pose_door(door: Dictionary) -> void:
	var progress: float = door.progress
	if door.has("panels"):
		var dx := smoothstep(0.0, 1.0, progress) * float(door.width)
		for i in 2:
			var leaf: Node3D = door.panels[i]
			leaf.position.x = dx * (-1.0 if i == 0 else 1.0)
			leaf.position.z = -progress * 0.15
			leaf.visible = progress < 1.0
	else:
		door.panel.position.y = 2.75 * progress
		door.panel.visible = progress < 1.0


func _make(parent: Node3D, extent: Vector3, at: Vector3, key: String) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = extent
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = _materials.material(key)
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh
