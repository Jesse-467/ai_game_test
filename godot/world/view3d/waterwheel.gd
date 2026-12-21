@tool
extends Node3D
## 真定溪畔的汲水轮。只以河岸占地决定朝向，轮轴一直跨过岸边的立柱。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const RADIUS := 1.19
const BLADES := 14
const RIM := Vector3(0, 0, PI * 0.5)
var _shaft := Node3D.new()
var _foam: Array[Node3D] = []
var _rate := 0.0


func build(land: District, item: District.Prop, mats: Materials) -> void:
	name = "Waterwheel3D"
	set_meta(&"site", "chest_waterwheel")
	var bank := Grid.cell(item.anchor)
	var near := Vector2i.LEFT
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		if land.surface(bank + side) == District.Surface.WATER:
			near = side
			break
	var river := Vector2(near)
	var axis := item.anchor + river * (Grid.TILE * 0.787)
	position = Space.to_3d(axis, Space.WATER_LEVEL)
	# 木座顺斜岸略错开，让桨板入水且不横出岸边的三格范围。
	rotation.y = atan2(river.y, -river.x) - 0.36
	var kit := Workshop.new(mats)
	_frame(kit)
	_hub(kit)
	_splash(kit)
	kit.flush()


func _frame(kit: Workshop) -> void:
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * 0.531, 0, 0)
		kit.box(self, base + Vector3.UP * 0.04, Vector3(0.302, 0.4, 1.34), "stone_wall")
		kit.box(self, base + Vector3.UP * 0.29, Vector3(0.247, 0.165, 1.54), "wood_dark")
		kit.box(self, base + Vector3.UP * 0.84, Vector3(0.167, 1.18, 0.177), "carved")
		kit.box(self, base + Vector3.UP * 1.31, Vector3(0.255, 0.172, 0.344), "wood_dark")
		for direction: float in [-1, 1]:
			kit.strip(self, base + Vector3(0, 0.337, direction * 0.64), base + Vector3.UP * 1.19, 0.117, "wood_warm")
			kit.bead(self, base + Vector3(side * 0.1, 0.322, direction * 0.64), Vector3.ONE * 0.093, "bronze")
		kit.drum(self, base + Vector3.UP * 1.084, 0.342, 0.182, "iron", RIM)


func _hub(kit: Workshop) -> void:
	_shaft.position.y = 1.084
	add_child(_shaft)
	kit.drum(_shaft, Vector3.ZERO, 0.196, 1.54, "wood_dark", RIM)
	for sign_x: float in [-1.0, 1.0]:
		var axle := Vector3.RIGHT * sign_x * 0.313
		kit.drum(_shaft, axle, 0.388, 0.21, "bronze", RIM)
		kit.band(_shaft, axle, RADIUS * 2.0, 0.116, "wood_warm", RIM)
		kit.band(_shaft, axle, RADIUS * 1.48, 0.074, "wood_dark", RIM)
		kit.drum(_shaft, Vector3(sign_x * 0.706, 0, 0), 0.193, 0.087, "bronze", RIM)
	for i in BLADES:
		var turn := TAU * i / BLADES
		var arm := Vector3(0.0, cos(turn), sin(turn))
		var pitch := Vector3(turn, 0.0, 0.0)
		for sign_x: float in [-1, 1]:
			var axle := Vector3.RIGHT * sign_x * 0.306
			kit.strip(_shaft, axle, axle + arm * RADIUS, 0.088, "wood_dark")
			kit.bead(_shaft, axle * 1.25 + arm * RADIUS * 0.958, Vector3.ONE * 0.085, "bronze")
		kit.box(_shaft, arm * RADIUS, Vector3(0.74, 0.091, 0.335), "board", pitch)
		kit.box(_shaft, arm * RADIUS + Vector3(0, -sin(turn), cos(turn)) * 0.132,
			Vector3(0.71, 0.177, 0.044), "carved", pitch)


func _splash(kit: Workshop) -> void:
	for i in 8:
		var group := Node3D.new()
		add_child(group)
		_foam.append(group)
		group.position = Vector3(-0.5 + float(i % 4) / 3.0, 0.027, 0.49 + 0.08 * float(i / 4))
		kit.bead(group, Vector3.ZERO, Vector3(0.167, 0.068, 0.14), "foam")
		kit.bead(group, Vector3(-0.04, 0.068, 0.135), Vector3(0.073, 0.038, 0.103), "foam")


func advance(delta: float, time: float, turning: bool) -> void:
	_rate = move_toward(_rate, 1.06 if turning else 0.0, delta * 1.73)
	if _rate > 0.0:
		_shaft.rotate_x(-delta * _rate)
	for i in _foam.size():
		var group := _foam[i]
		group.visible = _rate > 0.057
		if group.visible:
			var t := fposmod(time * 1.6 + i * 0.373, 1.0)
			group.position.y = 0.011 + 0.16 * (1.0 - t) * sin(PI * t)
			group.position.z = 0.409 + 0.637 * t
			group.scale = Vector3.ONE * maxf(0.01, sin(PI * t))
