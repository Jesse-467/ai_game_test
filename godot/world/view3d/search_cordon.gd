@tool
extends Node3D
## 西仓军令状的实物边界。只在搜查区切换时装配，四边共用一批木桩、麻绳和红布结。
## 通行与撤场仍由剧情决定，不增设碰撞、交互点或新的每帧更新。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const EDGE := 0.08
const TIE := 0.233
const POST_GAP := 2.0
const WALL_MARGIN := 0.203

var _land: District
var _kit: Workshop
var _walls: Array[Rect2i] = []
var _plants := PackedVector2Array()
var _pegs := {}


func build(district: District, area: Rect2i, stock: Materials) -> void:
	if not area.has_area():
		return
	_land = district
	_kit = Workshop.new(stock)
	_read_edges(area)
	# 起止点是格边。顺时针布索，相邻两段的端桩只在转角处立一次。
	_side(area.position, Vector2i.RIGHT, area.size.x)
	_side(Vector2i(area.end.x, area.position.y), Vector2i.DOWN, area.size.y)
	_side(area.end, Vector2i.LEFT, area.size.x)
	_side(Vector2i(area.position.x, area.end.y), Vector2i.UP, area.size.y)
	_kit.flush()
	_land = null
	_kit = null
	_walls.clear()
	_plants.clear()
	_pegs.clear()


func _read_edges(area: Rect2i) -> void:
	var near := area.grow(1)
	_walls.append_array(_land.walls)
	_walls.append_array(_land.cliffs)
	for item in _land.objects:
		if item.architecture:
			# 建筑看实占。营门只看门墩，不能把门楼下的净空也当作墙。
			if item.footprint.intersects(near):
				_walls.append(item.footprint)
			_walls.append_array(item.supports)
		elif item.sheet == "beside" and near.has_point(Grid.cell(item.anchor)):
			# 草丛和树冠不会封路，只给根部附近的桩让位。
			_plants.append(item.anchor * Space.SCALE)


func _side(corner: Vector2i, along: Vector2i, length: int) -> void:
	var axis := Vector2(along)
	var outward := Vector2(axis.y, -axis.x)
	var start := -1
	for i in range(length + 1):
		var middle := Vector2(corner) + axis * (i + 0.5)
		if i < length and not _against_wall(middle, outward):
			if start < 0:
				start = i
			continue
		if start < 0:
			continue
		var origin := Vector2(corner) + EDGE * outward
		var first := origin + axis * (start + (-EDGE if start == 0 else WALL_MARGIN))
		var last := origin + axis * (i + (EDGE if i == length else -WALL_MARGIN))
		_run(first, last, axis)
		start = -1


func _against_wall(middle: Vector2, outward: Vector2) -> bool:
	var inside := Vector2i((middle - outward * 0.5).floor())
	var outside := Vector2i((middle + outward * 0.5).floor())
	for footprint in _walls:
		if footprint.has_point(inside) or footprint.has_point(outside):
			return true
	return false


func _run(first: Vector2, last: Vector2, axis: Vector2) -> void:
	var count := maxi(1, roundi(first.distance_to(last) / POST_GAP))
	var previous := first
	_post(first)
	for i in range(1, count + 1):
		var point := first.lerp(last, float(i) / count)
		if i < count:
			point = _clear_root(point, axis)
		_post(point)
		_span(previous, point)
		previous = point


func _clear_root(point: Vector2, axis: Vector2) -> Vector2:
	for root in _plants:
		var difference := point - root
		if difference.length_squared() < 0.29 * 0.29:
			return point + axis * (0.29 if difference.dot(axis) >= 0 else -0.29)
	return point


func _floor_at(point: Vector2) -> Vector3:
	var logical := point * Grid.TILE
	return Space.to_3d(logical, Space.ground_y(_land, logical))


func _post(point: Vector2) -> void:
	var pixel := Vector2i((point * Grid.TILE).round())
	if _pegs.has(pixel):
		return
	_pegs[pixel] = true
	var base := _floor_at(point)
	_kit.drum(self, base + Vector3.UP * 0.136, 0.087, 0.306, "wood_dark")
	_kit.drum(self, base + Vector3.UP * 0.297, 0.098, 0.031, "wood_warm")
	_kit.drum(self, base + Vector3.UP * TIE, 0.121, 0.066, "straw")


func _span(first: Vector2, last: Vector2) -> void:
	# 每跨取五个地面高度，红穗只沿绳向下，不伸向可走一侧。
	var sag := minf(0.078, first.distance_to(last) * 0.041)
	var start := _floor_at(first) + Vector3.UP * TIE
	for i in range(1, 5):
		var t := i * 0.25
		var point := _floor_at(first.lerp(last, t))
		point.y += TIE - 4.0 * sag * t * (1.0 - t)
		_kit.strip(self, start, point, 0.039, "straw", true)
		if i == 2:
			_knot(point)
		start = point


func _knot(at: Vector3) -> void:
	_kit.box(self, at, Vector3(0.088, 0.064, 0.073), "banner_red", Vector3(0.0, 0.33, -0.17))
	_kit.strip(self, at, at + Vector3(-0.036, -0.103, 0.008), 0.042, "banner_red")
	_kit.strip(self, at, at + Vector3(0.053, -0.084, -0.009), 0.037, "banner_red")
