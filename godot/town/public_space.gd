extends RefCounted
## 市井动线与场景通行是两套约束。剧情门即使已开，居民也不会抄近路穿过案发地或密室。
## 这里只限制常驻居民与禽畜，不对玩家、剧情人物或动态碰撞层作任何改动。

const Grid = preload("res://world/grid.gd")
const Seasons = preload("res://core/seasons.gd")

# 半开矩形。路人不会进入，动物活动框也须避开。
const PRIVATE := {
	"yantai_academy": [Rect2i(46, 19, 5, 8), Rect2i(46, 27, 3, 26)],
	"jisheng_hall": [Rect2i(46, 29, 3, 17)],
	"zhuo_office": [Rect2i(46, 19, 3, 32), Rect2i(49, 35, 3, 4)],
	"changshe_outskirts": [Rect2i(29, 8, 55, 26), Rect2i(17, 33, 11, 7), Rect2i(16, 53, 9, 9)],
	"yingchuan_academy": [Rect2i(37, 14, 28, 12), Rect2i(39, 26, 20, 8), Rect2i(38, 34, 20, 11)],
	"changshe_market": [
		Rect2i(42, 32, 11, 9),
		Rect2i(71, 31, 7, 7),
		Rect2i(63, 51, 22, 17),
		Rect2i(53, 10, 15, 14)
	],
	"jiwu_valley": [Rect2i(3, 3, 40, 25), Rect2i(52, 33, 19, 17), Rect2i(57, 26, 9, 8)],
	"herb_valley": [Rect2i(3, 3, 90, 21)],
	"yingchuan_shrine": [Rect2i(0, 0, 96, 52)],
	"guangzong_front": [
		Rect2i(0, 0, 30, 30),
		Rect2i(26, 8, 11, 12),
		Rect2i(30, 21, 11, 11),
		Rect2i(37, 11, 10, 10),
		Rect2i(10, 31, 16, 11),
		Rect2i(42, 49, 11, 9)
	],
	"wancheng": [Rect2i(0, 0, 96, 42), Rect2i(34, 49, 8, 5), Rect2i(59, 42, 8, 9)],
	"luoyang": [
		Rect2i(60, 0, 36, 33),
		Rect2i(64, 40, 21, 11),
		Rect2i(9, 5, 30, 18),
		Rect2i(9, 21, 17, 16),
		Rect2i(27, 35, 6, 6),
		Rect2i(14, 44, 9, 8),
		Rect2i(52, 35, 7, 6),
		Rect2i(45, 24, 9, 6)
	],
	"yingchuan_court": [
		Rect2i(30, 14, 34, 26),
		Rect2i(64, 14, 14, 16),
		Rect2i(44, 50, 7, 8),
		Rect2i(26, 39, 8, 6),
		Rect2i(61, 39, 6, 6)
	],
	"beihai": [Rect2i(53, 23, 14, 10), Rect2i(42, 41, 12, 8), Rect2i(34, 30, 8, 6)],
	"luoyang_curfew": [
		Rect2i(0, 0, 96, 39),
		Rect2i(25, 33, 43, 20),
		Rect2i(19, 55, 11, 9),
		Rect2i(55, 49, 9, 9),
		Rect2i(65, 41, 19, 10)
	],
	"chenliu_bridge": [
		Rect2i(0, 0, 52, 39),
		Rect2i(11, 39, 17, 13),
		Rect2i(39, 48, 11, 11),
		Rect2i(51, 0, 16, 72),
		Rect2i(66, 29, 5, 5),
		Rect2i(75, 26, 9, 11)
	],
	"suanzao": [Rect2i(39, 27, 21, 24), Rect2i(17, 12, 19, 16), Rect2i(21, 28, 7, 6), Rect2i(59, 50, 7, 6)],
	"yangren": [Rect2i(0, 0, 96, 42), Rect2i(65, 38, 12, 5), Rect2i(42, 47, 11, 10)],
	"luoyang_ruins": [
		Rect2i(0, 0, 96, 37),
		Rect2i(0, 29, 21, 17),
		Rect2i(27, 39, 36, 16),
		Rect2i(44, 41, 11, 11)
	],
	"hangu": [Rect2i(0, 40, 42, 32), Rect2i(68, 0, 28, 57), Rect2i(43, 38, 12, 10), Rect2i(42, 0, 12, 17)],
	"changan": [
		Rect2i(59, 0, 33, 40),
		Rect2i(40, 11, 17, 24),
		Rect2i(35, 37, 10, 9),
		Rect2i(34, 53, 6, 8),
		Rect2i(42, 49, 3, 10),
		Rect2i(45, 49, 10, 19),
		Rect2i(44, 60, 1, 8),
		Rect2i(55, 52, 8, 9),
		Rect2i(10, 35, 10, 7)
	],
	"meiwu": [Grid.BOUNDS]
}
# 允许经过的公开门道，不能驻足说话或占为工作位置。
const THRESHOLDS := {
	"zhuojun_inn": [Vector2i(21, 19), Vector2i(23, 32), Vector2i(47, 14)],
	"yantai_academy": [Vector2i(47, 29), Vector2i(34, 40), Vector2i(61, 40), Vector2i(35, 51)],
	"jisheng_hall": [Vector2i(47, 37)],
	"zhuo_office": [Vector2i(35, 29), Vector2i(47, 29), Vector2i(60, 29)],
	"changshe_outskirts": [Vector2i(19, 42), Vector2i(46, 42)],
	"yingchuan_academy": [Vector2i(47, 10), Vector2i(47, 24), Vector2i(47, 44), Vector2i(47, 59)],
	"changshe_market": [Vector2i(47, 59), Vector2i(61, 22), Vector2i(71, 52)],
	"jiwu_valley": [Vector2i(47, 35), Vector2i(61, 39), Vector2i(80, 27)],
	"herb_valley": [Vector2i(48, 47), Vector2i(48, 25), Vector2i(61, 17)],
	"yingchuan_shrine": [Vector2i(47, 50), Vector2i(54, 15)],
	"guangzong_front": [
		Vector2i(14, 31),
		Vector2i(37, 31),
		Vector2i(56, 31),
		Vector2i(74, 31),
		Vector2i(35, 49)
	],
	"wancheng": [Vector2i(22, 42), Vector2i(47, 42), Vector2i(74, 42), Vector2i(47, 27), Vector2i(72, 26)],
	"luoyang": [Vector2i(47, 64), Vector2i(73, 50), Vector2i(49, 25), Vector2i(42, 43), Vector2i(54, 35)],
	"yingchuan_court": [Vector2i(47, 57), Vector2i(47, 38)],
	"beihai": [
		Vector2i(30, 52),
		Vector2i(48, 52),
		Vector2i(65, 52),
		Vector2i(60, 32),
		Vector2i(48, 40),
		Vector2i(48, 23)
	],
	"luoyang_curfew": [Vector2i(47, 64), Vector2i(73, 50), Vector2i(66, 32), Vector2i(68, 32)],
	"chenliu_bridge": [Vector2i(23, 50), Vector2i(51, 31), Vector2i(67, 31), Vector2i(46, 36)],
	"suanzao": [Vector2i(47, 60), Vector2i(62, 51), Vector2i(47, 34)],
	"yangren": [Vector2i(47, 51), Vector2i(51, 29), Vector2i(49, 12)],
	"luoyang_ruins": [Vector2i(47, 64), Vector2i(15, 41), Vector2i(49, 25)],
	"hangu": [Vector2i(48, 10), Vector2i(79, 48), Vector2i(34, 54)],
	"changan": [Vector2i(38, 46), Vector2i(65, 49), Vector2i(64, 33), Vector2i(48, 67), Vector2i(47, 12)]
}

# 留在各自厅堂的一侧，拥挤时也不在墙的另一侧补站，更不会过门打断剧情。
const INDOOR := {
	"yantai_academy": [
		Rect2i(39, 20, 7, 9), Rect2i(30, 32, 8, 8), Rect2i(58, 32, 8, 8), Rect2i(31, 46, 8, 5)
	],
	"jisheng_hall": [
		Rect2i(41, 30, 5, 7), Rect2i(49, 30, 5, 7), Rect2i(39, 25, 16, 4),
		Rect2i(37, 38, 9, 4), Rect2i(49, 38, 5, 4)
	],
	"zhuo_office": [Rect2i(32, 20, 6, 9), Rect2i(57, 20, 7, 9)],
	"changan": [Rect2i(31, 36, 4, 10), Rect2i(59, 41, 4, 8), Rect2i(68, 41, 3, 8)]
}
const FOOT := Vector2(11.0, 11.0)
const MAX_PROBE := Grid.TILE * 0.25
const CIRCUIT_MARGIN := 4

var limited := false
var _excluded := PackedByteArray()
var _rooms: Array = []
var _sectors: Array[Rect2i] = []


## 洛阳沿用地区编号，戒严后换一份名册、畜栏与通行边界。其余地区直接使用原编号。
static func schedule(region: String, state: Dictionary) -> String:
	if region == "luoyang" and state.has("currentSeason") and Seasons.map_season(state) == "T5":
		return "luoyang_curfew"
	return region


func _init(region: String, location: Dictionary, pens: Array[Rect2i] = []) -> void:
	var areas: Dictionary = location.get("grounds", {})
	if areas.has("granary_search"):
		_reserve_perimeter(areas.granary_search)
	limited = PRIVATE.has(region)
	if not limited:
		return
	_rooms = INDOOR.get(region, [])
	_excluded.resize(Grid.SIZE.x * Grid.SIZE.y)
	_excluded.fill(0)
	for region_rect: Rect2i in PRIVATE[region]:
		_exclude(region_rect)
	# 仅兽群地面可给自家畜栏保留空地。下方的剧情实物、隐藏线索、门口仍有最高优先级。
	for pen in pens:
		_fill(pen, 0)
	if region == "luoyang" and areas.has("post"):
		# 传书人易容与调包之间，巡卒仍在原处。传舍南沿也须避开整段巡哨区。
		_exclude(areas.post)
	if areas.has("command_tent"):
		# 行辕开帐时，民众与牲畜仍在帐外活动。军令尚未到场前也不占门心。
		var tent: Rect2i = areas.command_tent
		_exclude(tent)
		_exclude(Rect2i(tent.position.x + 4, tent.end.y, 3, 1))
	if location.has("exit"):
		# 附院南门中格、两侧各一格及门内两格都留给玩家。
		_exclude(Rect2i(location.exit.x - 1, location.exit.y - 2, 3, 3))
	# 包括尚未露面的隐藏物件。不能用一个停在地砖上的人或一群羊提前指示它。
	for site in location.get("npcs", []):
		var margin := 1 if site.get("hidden", false) else 0
		_exclude(Rect2i(site.x, site.y, 1, 1).grow(margin))


## 内圈和四条外街按原日程选一侧。木桩尚未立起时就留好路线，封场时不推人。
func _reserve_perimeter(cordon: Rect2i) -> void:
	_sectors.append(cordon)
	_sectors.append(Rect2i(0, 0, cordon.position.x, Grid.SIZE.y))
	_sectors.append(Rect2i(cordon.end.x, 0, Grid.SIZE.x - cordon.end.x, Grid.SIZE.y))
	_sectors.append(Rect2i(0, 0, Grid.SIZE.x, cordon.position.y))
	_sectors.append(Rect2i(0, cordon.end.y, Grid.SIZE.x, Grid.SIZE.y - cordon.end.y))


func _exclude(request: Rect2i) -> void:
	_fill(request, 1)


func _fill(request: Rect2i, value: int) -> void:
	var rect := request.intersection(Grid.BOUNDS)
	for y in range(rect.position.y, rect.end.y):
		var row := y * Grid.SIZE.x
		for x in range(rect.position.x, rect.end.x):
			_excluded[row + x] = value


func allows(tile: Vector2i) -> bool:
	return not limited or (Grid.BOUNDS.has_point(tile) and not _excluded[Grid.index(tile)])


## 地形碰撞由地图服务检查。这里补上剧情留白的脚掌四角，避免斜行时擦入触发格。
func fits(point: Vector2, area: Rect2i = Grid.BOUNDS) -> bool:
	if not limited and _sectors.is_empty():
		return true
	var low := Grid.cell(point - FOOT)
	var high := Grid.cell(point + FOOT)
	# 停留点和途经点都受同一侧限制，临时让路也留出脚掌余量。
	if not _sectors.is_empty() and (not area.has_point(low) or not area.has_point(high)):
		return false
	if low == high:
		return allows(low)
	return allows(low) and allows(high) and allows(Vector2i(low.x, high.y)) and allows(Vector2i(high.x, low.y))


func covers(start: Vector2, finish: Vector2, area: Rect2i = Grid.BOUNDS) -> bool:
	if not limited and _sectors.is_empty():
		return true
	if not fits(finish, area):
		return false
	var steps := ceili(start.distance_to(finish) / MAX_PROBE)
	for i in range(1, steps):
		if not fits(start.lerp(finish, i / float(steps))):
			return false
	return true


## 给本人的巡回路线留出绕摊、避树的空间，不能为了找近邻走到城门另一头。
func circuit(places: Array[Vector2i]) -> Rect2i:
	if places.is_empty() or (not limited and _sectors.is_empty()):
		return Grid.BOUNDS
	for room: Rect2i in _rooms:
		if room.has_point(places[0]):
			return room
	var low := places[0]
	var high := places[0]
	for point in places:
		low = low.min(point)
		high = high.max(point)
	var span := Rect2i(low, high - low + Vector2i.ONE)
	for sector in _sectors:
		if sector.encloses(span):
			return sector
	# 后续排班若意外横穿围栏，先让本人留在出发一侧。
	for sector in _sectors:
		if sector.has_point(places[0]):
			return sector
	return span.grow(CIRCUIT_MARGIN).intersection(Grid.BOUNDS)
