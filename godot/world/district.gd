@tool
extends RefCounted
## 区域蓝图。地图画师用格坐标描述街道、河道、地标和街景。
## 贴图范围与实际占地分开，树冠、飞檐和门楼可从下方穿过。
const Grid = preload("res://world/grid.gd")
enum Surface { GRASS, SNOW, EARTH, PATH, STONE, WATER, BOARD, FIELD, GRAIN }
enum Trade { WINE, PRODUCE, CLOTH, MEDICINE, PULSE, FISH }
enum Service { TEA, WINE, MEAL, SOUP, POT, VAT, MEDICINE, COUNTER_TEA }
## 同一格可同时有地表、建筑和活动物阻挡。各系统只改自己的一位，导航只问是否非零。
enum Barrier { TERRAIN = 1, FIXED = 2, MOVABLE = 4 }

class Prop:
	var sheet: String
	var index: int
	var size_m: Vector2
	var contact := 0.94
	var bounds: Rect2
	var anchor: Vector2
	var footprint: Rect2i
	var depth: float
	var shadow: bool
	var behind_room := false
	var flip: bool
	var label: String
	var door := Vector2.ZERO
	var destination := ""
	var paired_lamps := true
	var pennant := ""
	var canopy := false
	var architecture := false
	var supports: Array[Rect2i] = []

class Hall:
	var kind: String
	var floor_area: Rect2i
	var doorway: int

	## 共用同一片门洞。通行、门面、切顶和名签避让都从这里取得范围。
	func entrance() -> Rect2i:
		return Rect2i(doorway - 1, floor_area.end.y - 1, 3, 1)


class Mark:
	var name: String
	var cell: Vector2i
	var text: String

var id: String
var season: String
var climate: String
## 只替换表面纹理。地形层、格子高差和行走阻挡保持独立。
var ground_skins: Dictionary = {}
var sites: Dictionary = {}
var grounds: Dictionary = {}
var scene_props: Dictionary = {}
var lockboxes: Dictionary = {}
var site_models: Dictionary = {}
var hideouts: Array[Rect2i] = []
var landmarks: Array[Dictionary] = []
var gates: Array[Dictionary] = []
var passages: Array[Dictionary] = []
var cascades: Array[Rect2i] = []
var winter: bool
var ground := PackedByteArray()
var blocked := PackedByteArray()
var elevations := PackedFloat32Array()
var objects: Array[Prop] = []
var signs: Array[Prop] = []
var marks: Array[Mark] = []
var lights := PackedVector2Array()
var rooms: Array[Rect2] = []
var halls: Array[Hall] = []
var galleries: Array[Rect2] = []
var bridges: Array[Rect2i] = []
var breakaways := {}
var river_cells: Array[Vector2i] = []
var water_opacity := 0.89
var _covered_water: Dictionary = {}
var walls: Array[Rect2i] = []
var cliffs: Array[Rect2i] = []
var rng := RandomNumberGenerator.new()


func _init(area: String, theme: String) -> void:
	id = area
	climate = theme
	winter = climate == "winter"
	rng.seed = hash(area)
	ground.resize(Grid.SIZE.x * Grid.SIZE.y)
	blocked.resize(ground.size())
	ground.fill(Surface.SNOW if winter else (Surface.EARTH if climate in ["war_camp", "dust", "fire", "vault"] else Surface.GRASS))


func surface(tile: Vector2i) -> int:
	if not Grid.BOUNDS.has_point(tile):
		return -1
	return ground[Grid.index(tile)]


func point(id_key: String) -> Vector2i:
	return sites.get(id_key, Vector2i(-1, -1))


func concealed(at: Vector2) -> bool:
	var tile := Grid.cell(at)
	for patch in hideouts:
		if patch.has_point(tile):
			return true
	return false


## 不可点燃的低草与巡哨盲区严格共边。
func reeds(rect: Rect2i) -> void:
	hideouts.append(rect)
	paint(rect, Surface.FIELD)


func clearable(rect: Rect2i, flag: String) -> void:
	passages.append({"area": rect, "flag": flag})
	movable(rect, true)


func gate(rect: Rect2i, flag: String) -> void:
	gates.append({"area": rect, "flag": flag})
	clearable(rect, flag)


func cliff(rect: Rect2i) -> void:
	cliffs.append(rect)
	obstacle(rect)


## 同一段直墙上的出入口从洞宽切分，软门槛和实体门板不会左右错开一格。
func partition(span: Rect2i, opening: Rect2i, flag: String) -> void:
	if not span.encloses(opening):
		push_error("门洞超出墙面 %s · %s" % [id, flag])
		return
	var before := span
	var after := span
	if span.size.x >= span.size.y:
		before.end = Vector2i(opening.position.x, span.end.y)
		after = Rect2i(opening.end.x, span.position.y, span.end.x - opening.end.x, span.size.y)
	else:
		before.end = Vector2i(span.end.x, opening.position.y)
		after = Rect2i(span.position.x, opening.end.y, span.size.x, span.end.y - opening.end.y)
	wall(before)
	gate(opening, flag)
	wall(after)


## 传入的矩形是净空。四道墙放在外一格，开门点由地区蓝图指定，可在任一立面开口。
func enclosure(floor_space: Rect2i, entry: Rect2i, flag: String) -> void:
	var start := floor_space.position
	var end := floor_space.end
	var west := Rect2i(start.x - 1, start.y, 1, floor_space.size.y)
	var east := Rect2i(end.x, start.y, 1, floor_space.size.y)
	var north := Rect2i(start.x - 1, start.y - 1, floor_space.size.x + 2, 1)
	var south := Rect2i(start.x - 1, end.y, floor_space.size.x + 2, 1)
	for span: Rect2i in [west, east, north, south]:
		if span.encloses(entry):
			partition(span, entry, flag)
		else:
			wall(span)


func wall(rect: Rect2i) -> void:
	if not rect.has_area():
		return
	walls.append(rect)
	obstacle(rect)


## 同一个模型可以分阶段承接不同动作。切换动作仍以各自脚点及可见条件为准。
func share_prop(site: String, model_site: String) -> void:
	scene_props[site] = true
	site_models[site] = model_site


func install_lockbox(id_key: String, anchor: Vector2) -> void:
	lockboxes[id_key] = anchor
	scene_props[id_key] = true
	movable(Rect2i(Grid.cell(anchor), Vector2i.ONE), true)


## 地区特有的实体布景。占地和渲染只能读取同一块地界。
func landmark(kind: String, area: Rect2i, solid: bool = true, variant: int = 0, site := "") -> void:
	if kind.begins_with("rig_"):
		site = kind.trim_prefix("rig_")
	if not site.is_empty():
		scene_props[site] = true
	landmarks.append({"kind": kind, "area": area, "variant": variant, "site": site})
	if solid:
		obstacle(area)


func paint(rect: Rect2i, material: int, solid: bool = false) -> void:
	var area := rect.intersection(Grid.BOUNDS)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var key := Grid.index(Vector2i(x, y))
			ground[key] = material
			_block(key, Barrier.TERRAIN, solid)


func obstacle(rect: Rect2i) -> void:
	_occupy(rect, Barrier.FIXED, true)


func movable(rect: Rect2i, present: bool) -> void:
	_occupy(rect, Barrier.MOVABLE, present)


func _occupy(rect: Rect2i, layer: Barrier, present: bool) -> void:
	var area := rect.intersection(Grid.BOUNDS)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			_block(Grid.index(Vector2i(x, y)), layer, present)


func _block(key: int, layer: Barrier, enabled: bool) -> void:
	if enabled:
		blocked[key] |= layer
	else:
		blocked[key] &= ~layer


## 推车、巨石、断梁的活动部分使用独立阻挡。两侧留下的基座始终不可穿行。
func obstruction(kind: String, footprint: Rect2i, opening: Rect2i, flag: String,
		variant := 0, site := "") -> void:
	if not footprint.encloses(opening):
		push_error("清障范围超出模型占地 %s · %s" % [id, kind])
		return
	landmark(kind, footprint, false, variant, site)
	for y in range(footprint.position.y, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			var tile := Vector2i(x, y)
			if not opening.has_point(tile):
				obstacle(Rect2i(tile, Vector2i.ONE))
	clearable(opening, flag)


func prop(sheet: String, tile: int, x: float, y: float, w: float, h: float,
		solid_width: int = 0, solid_depth: int = 1, caption: String = "") -> Prop:
	var item := Prop.new()
	item.sheet = _asset_group(sheet, tile)
	if sheet == "market" and tile == 7:
		item.sheet = "findings"
		tile = 12
	elif sheet == "market" and tile in [4, 8, 10]:
		tile = {4: 5, 8: 4, 10: 6}[tile]
	if sheet == "borough" and tile in [1, 3, 5]:
		item.sheet = "hamlet"
		tile = (3 if winter else 0) + [1, 3, 5].find(tile)
	elif sheet == "iso_interior":
		item.sheet = "han_interior"
	item.index = tile
	item.label = caption
	item.shadow = true
	item.anchor = Vector2(x + 0.5, y + 0.5) * Grid.TILE
	item.size_m = Vector2(w, h)
	item.architecture = item.sheet in [
		"iso_houses", "iso_houses_winter", "iso_halls", "iso_halls_winter", "iso_camp", "hamlet"
	]
	if item.sheet == "han_interior":
		item.contact = [0.81, 0.81, 0.76, 0.88, 0.89, 0.89, 0.8, 0.84, 0.89][tile]
	elif item.sheet == "furnishings":
		item.contact = [0.8, 0.89, 0.85, 0.89, 0.84, 0.77, 0.92, 0.86, 0.83][tile]
	elif item.sheet == "iso_market":
		item.contact = 0.81
	item.depth = item.anchor.y
	item.bounds = Rect2(item.anchor - Vector2(w * 0.5, h * item.contact) * Grid.TILE,
		item.size_m * Grid.TILE)
	objects.append(item)
	if not caption.is_empty():
		signs.append(item)
	if solid_width > 0:
		var first_x := floori(x - (solid_width - 1) * 0.5)
		item.footprint = Rect2i(first_x, roundi(y) - solid_depth + 1, solid_width, solid_depth)
		obstacle(item.footprint)
	elif sheet == "landmarks" and tile == 6:
		item.footprint = Rect2i(floori(x) - 1, floori(y) - 1, 3, 3)
		obstacle(item.footprint)
	elif (sheet == "landmarks" and tile == 1) or (sheet == "camp_kit" and tile == 5):
		_gate_piers(item, sheet == "landmarks")
	return item


## 城门只阻挡两侧墩墙，营门只阻挡立柱。模型也逐个读取这些矩形。
func _gate_piers(gate: Prop, city: bool) -> void:
	var center := Grid.cell(gate.anchor)
	var span := maxi(5, roundi(gate.size_m.x))
	var pier := maxi(1, (span - 3) >> 1) if city else 1
	var depth := 2 if city else 1
	var side := (span - 1) >> 1
	for start in [center.x - side, center.x + side - pier + 1]:
		var footprint := Rect2i(start, center.y - depth + 1, pier, depth)
		gate.supports.append(footprint)
		obstacle(footprint)


func _asset_group(base: String, tile: int) -> String:
	match base:
		"landmarks":
			return "iso_halls_winter" if winter else "iso_halls"
		"borough":
			return "iso_houses_winter" if winter else "iso_houses"
		"camp_kit":
			return "iso_camp"
		"market":
			if tile in [0, 1, 2, 3, 4, 8, 10]:
				return "iso_market"
	return base


func building(sheet: String, tile: int, x: int, y: int, width: int, caption: String = "") -> Prop:
	var item := prop(sheet, tile, x, y, width + 0.9, (width + 0.9) * 0.66,
		width, maxi(2, roundi(width * 0.43)), caption)
	item.door = Grid.at(x, y + 1)
	return item


func tree(x: float, y: float, kind: int = 11, size: float = 3.3, solid: bool = true) -> void:
	var variety := rng.randi_range(0, 4)
	var item: Prop
	if winter:
		item = prop("beside" if variety == 1 else "props", 6 if variety == 1 else 8, x, y, size, size, 1 if solid else 0)
	elif variety < 3 or kind == 11:
		var index: int = [12, 14, 10, 14, 12][variety]
		if kind == 9:
			index = 3
		if kind == 10:
			index = 15
		item = prop("beside", index, x, y, size, size, 1 if solid else 0)
	else:
		item = prop("props", kind, x, y, size, size, 1 if solid else 0)
	item.flip = rng.randi_range(0, 1) == 1


func lamp(x: int, y: int, fire: bool = false) -> void:
	if fire:
		prop("props", 12, x, y, 1.45, 1.6, 1)
	else:
		prop("market", 12, x, y, 1.9, 2.4, 1)
	lights.append(Grid.at(x, y))


func rail(x: int, y: int, count: int) -> void:
	for i in count:
		prop("rail", 0, x + i * 2 + 0.5, y, 2.14, 1.35, 2)


## 各房间都从同一组边界派生木地板、后墙、前栏、门洞与遮雨范围。
func hall(rect: Rect2i, doorway_x: int, kind: String = "study") -> void:
	var unit := Hall.new()
	unit.floor_area = rect
	unit.doorway = clampi(doorway_x, rect.position.x + 2, rect.end.x - 3)
	unit.kind = kind
	halls.append(unit)
	rooms.append(Grid.bounds(rect))
	paint(rect, Surface.BOARD)
	obstacle(Rect2i(rect.position.x, rect.position.y, rect.size.x, 1))
	obstacle(Rect2i(rect.position.x, rect.position.y, 1, rect.size.y))
	for y in range(rect.position.y, rect.end.y):
		prop("rail", 1, rect.end.x - 1, y, 1, 1.35, 1)
	var gate := unit.entrance()
	for x in range(rect.position.x, rect.end.x - 1):
		if x < gate.position.x or x >= gate.end.x:
			prop("rail", 2, x, rect.end.y - 1, 1, 1.3, 1)


## 拼装连廊。透视廊顶不封路，人在廊下时只淡化头顶一段。
func gallery(x: int, y: int, length: int, sideways: bool = false) -> void:
	var step := Vector2.DOWN if sideways else Vector2.RIGHT
	var start := Vector2(x, y)
	var span := Vector2i(2, length) if sideways else Vector2i(length, 2)
	galleries.append(Grid.bounds(Rect2i(Vector2i(x,y), span)))
	var portions := maxi(1, roundi(length / 5.0))
	var width := length / float(portions)
	for i in portions:
		var center := start + step * ((i + 0.5) * width - 0.5)
		var part := prop("cloisters", 3 if winter else 0, center.x, center.y, width + 1.1, width + 0.1)
		part.canopy = true
		part.flip = sideways


func mark(label: String, x: int, y: int, note: String) -> void:
	var site := Mark.new()
	site.name = label
	site.cell = Vector2i(x, y)
	site.text = note
	marks.append(site)


func bridge(rect: Rect2i, gap := Rect2i(), broken_flag := "") -> void:
	# 上层是可走桥面，水体仍沿原河床流过桥底。保留陆地桥肩，不凭桥长猜水宽。
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := Vector2i(x, y)
			if surface(tile) == Surface.WATER or gap.has_point(tile):
				_covered_water[tile] = true
	paint(rect, Surface.BOARD)
	bridges.append(rect)
	if gap.has_area() and rect.encloses(gap) and not broken_flag.is_empty():
		breakaways[rect] = {"gap": gap, "flag": broken_flag, "broken": false}


func bed(tile: Vector2i) -> int:
	return Surface.WATER if _covered_water.has(tile) else surface(tile)


static func behind(at: Vector2, room: Rect2) -> bool:
	return (at.x < room.position.x or at.y < room.position.y) and at.x < room.end.x and at.y < room.end.y


func finish() -> void:
	for edge in [Rect2i(0, 0, 96, 2), Rect2i(0, 70, 96, 2), Rect2i(0, 0, 2, 72), Rect2i(94, 0, 2, 72)]:
		obstacle(edge)
	for y in Grid.SIZE.y:
		for x in Grid.SIZE.x:
			var at := Vector2i(x, y)
			if bed(at) == Surface.WATER:
				river_cells.append(at)
	objects.sort_custom(func(a: Prop, b: Prop) -> bool: return a.depth < b.depth)
