@tool
extends RefCounted
## 从实景蓝图提取锚点。城门优先取距守将最近、且确实有双墩的城楼。
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const District = preload("res://world/district.gd")
const Plume = preload("res://world/view3d/beacons/plume.gd")
const Kind = Plume.Kind

class Spot:
	var at: Vector3
	var kind: int
	var wind: float


var piers: Array[Rect2i] = []
var spots: Array[Spot] = []
var pipe := Rect2i()
var _land: District


func _init(district: District) -> void:
	_land = district
	match _land.id:
		"changan": _gate()
		"luoyang_ruins": _ruins()
		"wancheng": _moat()


func _solid(cell: Vector2i) -> bool:
	return Grid.BOUNDS.has_point(cell) and _land.blocked[Grid.index(cell)] != 0 \
		and _land.surface(cell) != District.Surface.WATER


func _spot(at: Vector2, height: float, kind: Kind, wind: float) -> void:
	var cell := Grid.cell(at)
	if not _solid(cell):
		return
	var point := Spot.new()
	point.at = Space.to_3d(at, Space.ground_y(_land, at) + height)
	point.kind = kind
	point.wind = wind
	spots.append(point)


func _site(tag: String) -> Rect2i:
	if not Grid.BOUNDS.has_point(_land.point(tag)):
		return Rect2i()
	for mark in _land.landmarks:
		if mark.kind == "rig_" + tag:
			return mark.area
	return Rect2i()


func _gate() -> void:
	for mark in _land.landmarks:
		if mark.kind == "beacon_pier" and _solid(mark.area.position):
			piers.append(mark.area)
	var defending := _land.point("t7_gate_final")
	if not Grid.BOUNDS.has_point(defending):
		return
	var target := Grid.middle(defending)
	var best := INF
	var entrance: District.Prop
	for item in _land.objects:
		if item.supports.size() != 2 or not item.sheet.begins_with("iso_halls"):
			continue
		var distance := item.anchor.distance_squared_to(target)
		if distance < best:
			best = distance
			entrance = item
	if not entrance:
		return
	var span := entrance.supports[0].merge(entrance.supports[1])
	for pier in entrance.supports:
		var west := pier.position.x == span.position.x
		var inner := pier.end.x - 1 if west else pier.position.x
		var brink := Grid.at(inner, pier.end.y - 1)
		_spot(brink, entrance.size_m.y * 0.623, Kind.TOWER, 1.0 if west else -0.768)
		_wall(span, west)
	for item in _land.objects:
		if item.sheet != "props" or item.index != 14 or not item.footprint.has_area():
			continue
		if item.anchor.distance_to(target) < span.size.x * 0.5 * Grid.TILE:
			_spot(item.anchor, item.size_m.y * 0.337, Kind.STANDARD, 1.0 if item.anchor.x < target.x else -1.0)


func _wall(span: Rect2i, west: bool) -> void:
	var best := INF
	var selected := Vector2i(-1, -1)
	for wall in _land.walls:
		if wall.end.y <= span.position.y or wall.position.y >= span.end.y or wall.size.x < 3:
			continue
		for x in range(wall.position.x, wall.end.x):
			if (west and x >= span.position.x) or (not west and x < span.end.x):
				continue
			var candidate := Vector2i(x, wall.position.y)
			var gap := absf(x - span.get_center().x)
			if gap >= best or not _solid(candidate) or _occupied(candidate):
				continue
			best = gap
			selected = candidate
	if Grid.BOUNDS.has_point(selected):
		# Terrain3D 墙身 2.3 米，压顶至 2.5 米。避开门墩和城楼屋身。
		_spot(Grid.middle(selected), 2.5, Kind.WALL, 1.0 if west else -0.734)


func _occupied(cell: Vector2i) -> bool:
	for item in _land.objects:
		if item.footprint.has_point(cell):
			return true
		for pier in item.supports:
			if pier.has_point(cell):
				return true
	return false


func _ruins() -> void:
	var clinic := _site("t6_infirmary")
	var library := _site("t6_books")
	var well := _site("t6_water")
	var timber := _site("t6_clutter")
	if clinic.has_area() and library.has_area() and well.has_area():
		var street := clinic.merge(library).merge(well).grow(maxi(clinic.size.x, library.size.x) + 2)
		for mark in _land.landmarks:
			if mark.kind != "rubble" or not street.has_point(mark.area.get_center()):
				continue
			var area: Rect2i = mark.area
			var nudge := sin(float(mark.variant) * 1.394) * 0.207
			var at := Grid.bounds(area).get_center() + Vector2(nudge, 0) * Grid.TILE
			_spot(at, 0.568 + nudge * 0.195, Kind.STREET, 0.864 + 0.451 * nudge)
	if library.has_area():
		_spot(Grid.bounds(library).get_center(), 0.738, Kind.LIBRARY, 0.868)
	if timber.has_area():
		# 断梁的东侧将成为通路。只在西侧未开放的残砖上撒灰。
		_spot(Grid.middle(timber.position), 0.268, Kind.BEAM, 0.715)
	var night := _land.point("t6_night")
	if Grid.BOUNDS.has_point(night):
		var fire := _closest_hearth(Grid.middle(night))
		if fire:
			_spot(fire.anchor, 0.776, Kind.CAMP, 0.736)


func _closest_hearth(at: Vector2) -> District.Prop:
	var candidate: District.Prop
	var nearest := 3.0 * Grid.TILE
	for item in _land.objects:
		if item.sheet != "props" or item.index != 12 or not item.footprint.has_area():
			continue
		var distance := item.anchor.distance_to(at)
		if distance < nearest:
			candidate = item
			nearest = distance
	return candidate


func _moat() -> void:
	pipe = _site("t3_oil_pipe")
	var pile := _site("t3_arrow_pile")
	if pile.has_area():
		_spot(Grid.bounds(pile).get_center(), 0.423, Kind.QUIVER, -0.723)
