@tool
extends RefCounted
## 一个地点的交互脚点、墙体占地和剧情区域只在载入地区时编排一次。
## 表中所有位置均是世界逻辑格。前后左右按上北下南，未使用镜头投影。
const Grid = preload("res://world/grid.gd")
## 三号仓、灶台与后巷共用同一圈搜查木桩。居民巡回、剧情封场和场景预览并用。
const GRANARY_SEARCH := Rect2i(12, 20, 24, 19)


static func for_location(location: Dictionary) -> Dictionary:
	var sites := {}
	for point in location.npcs:
		sites[point.id] = Vector2i(point.x, point.y)
	var plan := {}
	match location.id:
		"guangzong_camp": plan.granary_search = GRANARY_SEARCH
		"changshe_outskirts":
			var messenger: Vector2i = sites.t2_messenger
			plan.road_limit = _east_of(messenger.x + 6)
		"changshe_market": _market(plan, sites)
		"yingchuan_shrine": _shrine(plan, sites)
		"guangzong_front":
			plan.command_tent = Rect2i(sites.t3_huangfu + Vector2i(-4, -1), Vector2i(15, 8))
		"luoyang": _capital(plan, sites)
		"chenliu_bridge": _crossing(plan, sites)
		"luoyang_ruins":
			plan.sword_tomb = Rect2i(sites.t6_sword_soul + Vector2i(-6, -5), Vector2i(11, 12))
		"hangu":
			plan.old_fort = Rect2i(sites.t6_bronze_gate + Vector2i(-1, -15), Vector2i(13, 14))
			plan.bamboo = Rect2i(sites.t6_xuanzhen + Vector2i(-6, -5), Vector2i(10, 11))
		"changan": _prison(plan, sites)
		"meiwu": _dungeon(plan, sites)
	plan.make_read_only()
	return plan


static func _market(plan: Dictionary, sites: Dictionary) -> void:
	plan.farm = Rect2i(sites.t2_farmhouse + Vector2i(-4, -7), Vector2i(9, 7))
	plan.farm_floor = plan.farm.grow(-1)
	plan.apothecary = Rect2i(sites.t2_herb_lock + Vector2i(-7, 1), Vector2i(20, 14))
	plan.dozing_keeper = Rect2i(sites.t2_doorman + Vector2i.LEFT, Vector2i(3, 2))


static func _shrine(plan: Dictionary, sites: Dictionary) -> void:
	plan.temple_court = Rect2i(sites.t2_crane + Vector2i(-21, -1), Vector2i(43, 18))
	plan.vault = Rect2i(sites.t2_shrine_lamp + Vector2i(-10, -12), Vector2i(22, 10))
	plan.tiles = Rect2i(sites.t2_dart_tiles + Vector2i(-6, -3), Vector2i(13, 3))
	plan.safe_path = plan.tiles.grow_individual(-5, 0, -5, 0)


static func _capital(plan: Dictionary, sites: Dictionary) -> void:
	plan.disguised_gate = Rect2i(sites.t4_hq + Vector2i(-1, -1), Vector2i(2, 3))
	plan.headquarters = Rect2i(sites.t4_hq + Vector2i(1, -23), Vector2i(27, 25))
	plan.secret_library = Rect2i(sites.t4_vault + Vector2i(-4, -3), Vector2i(11, 4))
	plan.inner_hall = Rect2i(sites.t4_bronze_gate + Vector2i(-6, -10), Vector2i(13, 7))
	plan.mansion = Rect2i(sites.t5_climb + Vector2i(-5, -26), Vector2i(26, 25))
	plan.post = Rect2i(sites.t4_post + Vector2i(-8, -6), Vector2i(17, 10))


static func _crossing(plan: Dictionary, sites: Dictionary) -> void:
	var bridge := Rect2i(sites.t5_zhangliao + Vector2i(-7, -2), Vector2i(16, 5))
	plan.deck = bridge
	plan.breakaway = bridge.grow_individual(-1, 0, -1, 0)
	plan.east_bank = _east_of(plan.breakaway.end.x)
	plan.defence = _east_of(bridge.end.x - 4)
	plan.cellar = Rect2i(sites.t5_pill + Vector2i(-2, -3), Vector2i(5, 8))


static func _prison(plan: Dictionary, sites: Dictionary) -> void:
	var yard := Rect2i(sites.t7_disguise + Vector2i(-8, -17), Vector2i(24, 20))
	plan.prison = yard
	var gates: Array[Rect2i] = []
	for i in 3:
		var latch: Vector2i = sites["t7_lock_%d" % (i + 1)]
		gates.append(Rect2i(latch + Vector2i(1, -1), Vector2i(3, 1)))
	gates.make_read_only()
	plan.jail_gates = gates


static func _dungeon(plan: Dictionary, sites: Dictionary) -> void:
	plan.chamber = Rect2i(sites.t7_cell_gate + Vector2i(-11, -18), Vector2i(21, 15))
	plan.vault = Rect2i(sites.t7_lamp + Vector2i(-1, -11), Vector2i(24, 8))
	plan.threshold = Rect2i(sites.t7_map + Vector2i(-2, -3), Vector2i(5, 2))


static func _east_of(column: int) -> Rect2i:
	return Rect2i(column, 0, Grid.SIZE.x - column, Grid.SIZE.y)
