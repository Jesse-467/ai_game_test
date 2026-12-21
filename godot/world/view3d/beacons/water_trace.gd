@tool
extends Node3D
## 宛城外壕。水色只出现在紧邻铜管的实际水格，管身和断裂动作由机关层绘制。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Palette = preload("res://world/view3d/beacons/palette.gd")
const COLORS := [Color("b5dcb0"), Color("ead598"), Color("ae94c4")]

var _rings: MultiMesh
var _drops: MultiMesh
var _inlet: Vector3
var _landing: Vector3
var _facing: Basis
var _bounds: Rect2
var _flow := 0.0
var _goal := 0.0
var _set := false
var _elapsed := 0.0
var _last_frame := -1
var _last_time := -INF


func build(district: District, ink: Palette, area: Rect2i) -> bool:
	var water := _next_water(district, area)
	if not Grid.BOUNDS.has_point(water):
		return false
	_bounds = Grid.bounds(area.merge(Rect2i(water, Vector2i.ONE))).grow(2.0 * Grid.TILE)
	_facing = ink.facing
	position = Space.tile_center(water, Space.WATER_LEVEL + 0.027)
	var center := Grid.bounds(area).get_center()
	var above := Space.to_3d(center, Space.ground_y(district, center) + 0.462)
	var delta := above - position
	var direction := Vector3(signf(delta.x) if water.x < area.position.x or water.x >= area.end.x else 0.0,
		0, signf(delta.z) if water.y < area.position.y or water.y >= area.end.y else 0.0)
	# 贴着管壁靠近水沟的一端，与滩缘保留少量间隙。
	_inlet = direction * 0.674 + Vector3.UP * delta.y
	_landing = direction * 0.213
	var box := AABB(Vector3(-0.71, -0.046, -0.71), Vector3(1.42, 0.914, 1.42))
	_rings = Palette.batch(self, ink.ripple, COLORS.size(), box)
	_drops = Palette.batch(self, ink.fleck, 2, box)
	hide()
	return true


func _next_water(district: District, area: Rect2i) -> Vector2i:
	for side: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		var shift := Rect2i(area.position + side, area.size)
		for y in range(shift.position.y, shift.end.y):
			for x in range(shift.position.x, shift.end.x):
				var cell := Vector2i(x, y)
				if area.has_point(cell) or district.surface(cell) != District.Surface.WATER:
					continue
				if Grid.BOUNDS.has_point(cell) and district.blocked[Grid.index(cell)]:
					return cell
	return Vector2i(-1, -1)


func sync(flags: Dictionary) -> void:
	var armed := bool(flags.get("FLAG_T3_SUN_MET", false))
	var stopped := bool(flags.get("FLAG_T3_WANCHENG_OIL_OFF", false)) or bool(flags.get("FLAG_T3_WANCHENG_WON", false))
	_goal = 1.0 if armed and not stopped else 0.0
	if not _set:
		_flow = _goal
		_set = true


func advance(delta: float, time: float, area: Rect2) -> void:
	if _flow == 0.0 and _goal == 0.0:
		return
	if not _bounds.intersects(area):
		_flow = _goal
		_last_frame = -1
		if visible:
			hide()
		return
	if _last_frame >= 0 and time == _last_time:
		return
	_last_time = time
	_flow = move_toward(_flow, _goal, delta * 1.13)
	if _flow <= 0.0:
		hide()
		return
	_elapsed += delta
	var frame := floori(time * 24.0)
	if frame == _last_frame:
		return
	_last_frame = frame
	for i in _rings.instance_count:
		var age := fposmod(_elapsed * 0.511 + i / 3.0, 1.0)
		var lateral := 0.041 * sin(PI * age + i)
		var at := _landing * (1.0 - age) + Vector3(lateral, i * 0.004, 0)
		var basis := Basis(Vector3.UP, 0.159 * sin(age * TAU + i))
		var width := 0.111 + 0.711 * age
		var size := Vector3(width, 1, width * 0.789)
		_rings.set_instance_transform(i, Transform3D(basis.scaled_local(size), at))
		var tint: Color = COLORS[i]
		tint.a = 0.594 * _flow * sin(age * PI)
		_rings.set_instance_color(i, tint)
	for i in _drops.instance_count:
		var t := fposmod(_elapsed * 0.7665 + i * 0.5, 1.0)
		var current := _inlet.lerp(_landing, t)
		current.y = _inlet.y * (1.0 - t * t)
		_drops.set_instance_transform(i, Transform3D(_facing.scaled_local(Vector3(0.076, 0.168, 1)), current))
		_drops.set_instance_color(i, Color(COLORS[1], 0.68 * smoothstep(0.521, 1.0, _flow) * sin(PI * t)))
	show()
