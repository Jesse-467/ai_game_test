@tool
extends RefCounted
## 地区公共施工次序。先铺道路与场地，再放有占地的建筑、路边细节与林带。
const Courtyards = preload("res://world/regions/courtyards.gd")
const Regions = preload("res://core/region_catalog.gd")
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const City = preload("res://world/regions/zhuojun.gd")
const Village = preload("res://world/regions/changshan.gd")
const Camp = preload("res://world/regions/guangzong.gd")
const Dressing = preload("res://world/regions/streetscape.gd")
const SURFACE = District.Surface
const STREETS := [9, 28, 47, 66, 85]
const LANES := [12, 24, 36, 48, 60]
const AREAS := {
	"zhuojun_inn": City, "changshan_village": Village, "guangzong_camp": Camp
}


static func build(location: Dictionary, season: String) -> District:
	var when := Regions.season_for(location, season)
	var land := District.new(location.id, location.themes[when])
	land.season = when
	land.grounds = location.grounds
	for site in location.npcs:
		land.sites[site.id] = Vector2i(site.x, site.y)
	if location.id in AREAS:
		_roads(land)
		AREAS[location.id].plan(land)
	elif location.has("parentMap"):
		Courtyards.build(land, location)
	else:
		var plan: Script = load("res://world/regions/%s.gd" % location.id)
		plan.plan(land)
	if land.climate != "vault":
		_outskirts(land)
	Dressing.dress(land, location.npcs)
	# 场景物和地表各自负责占地。剧情点只描述交互，不覆写地基、栏杆或河面。
	land.finish()
	return land


static func _roads(land: District) -> void:
	var street := SURFACE.STONE if land.id == "zhuojun_inn" else SURFACE.PATH
	for x in STREETS:
		if x == 47 and land.id == "changshan_village":
			continue
		var width := 3 if x == 47 or land.id == "zhuojun_inn" else 2
		land.paint(Rect2i(x - 1, 3, width, 66), street)
	for y in LANES:
		var main: bool = y == 36
		var width := 4 if main else 2
		land.paint(Rect2i(0, y - 1, 96, width), street if main else SURFACE.PATH)
	# 主干渠以外的街沿各有变化，保留通往各处的横纵骨架。
	for y in range(6, 69):
		for x in range(4, 92):
			if land.surface(Vector2i(x, y)) not in [SURFACE.GRASS, SURFACE.SNOW, SURFACE.EARTH]:
				continue
			if land.rng.randf() > 0.18:
				continue
			if y - 1 in LANES or y + 2 in LANES or x + 2 in STREETS or x - 2 in STREETS:
				land.paint(Rect2i(x, y, 1, 1), SURFACE.PATH)


static func _outskirts(land: District) -> void:
	# 三张旧地图的可行范围一直延伸到两格边界。装饰林的根部落在界外。
	var rows := [0, 1, 70, 71] if land.id in AREAS else [1, 3, 69, 71]
	var columns := [0, 1, 94, 95] if land.id in AREAS else [0, 2, 93, 95]
	for x in range(0, Grid.SIZE.x, 2):
		for y in rows:
			if land.id == "changshan_village" and x in range(44, 52):
				continue
			land.tree(x + land.rng.randf_range(-0.5, 0.5), y + land.rng.randf_range(-0.35, 0.35),
				11, land.rng.randf_range(3.1, 5.3), false)
	for y in range(2, 71, 2):
		if y >= 34 and y <= 39:
			continue
		for x in columns:
			land.tree(x, y + land.rng.randf_range(-0.35, 0.35), 11, land.rng.randf_range(3.1, 4.7), false)
