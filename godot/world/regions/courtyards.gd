@tool
extends RefCounted
## 院落边界距建筑与室内地坪独立。院南只保留出门处，不借用地区行脚图。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const ROOMS := {
	"yantai_academy": preload("res://world/regions/academy.gd"),
	"jisheng_hall": preload("res://world/regions/pharmacy.gd"),
	"zhuo_office": preload("res://world/regions/office.gd")
}


static func build(land: District, location: Dictionary) -> void:
	var plan: Script = ROOMS[land.id]
	plan.plan(land)
	_fit_out(land)
	var bounds: Array = location.enclosure
	var court := Rect2i(bounds[0], bounds[1], bounds[2], bounds[3])
	var door := Vector2i(location.exit.x, location.exit.y)
	land.wall(Rect2i(court.position, Vector2i(court.size.x, 1)))
	for x in [court.position.x, court.end.x - 1]:
		land.wall(Rect2i(x, court.position.y + 1, 1, court.size.y - 1))
	land.wall(Rect2i(court.position.x + 1, door.y, door.x - 2 - court.position.x, 1))
	land.wall(Rect2i(door.x + 2, door.y, court.end.x - door.x - 3, 1))
	land.paint(Rect2i(door.x - 1, door.y - 2, 3, 3), District.Surface.STONE)
	land.obstacle(Rect2i(door.x - 1, door.y + 1, 3, 1))
	# 灯钩与外墙两端共用门墩占地，不再在墙后另立一根会挡住行人的灯柱。
	for side: int in [-1, 1]:
		var wall_tile := door + Vector2i(side * 2, 0)
		land.landmark("court_light", Rect2i(wall_tile, Vector2i.ONE), false)
		land.lights.append(Grid.middle(wall_tile) + Vector2.DOWN * Grid.TILE)
	land.mark("南门", door.x, door.y, "循南门出去，回到涿郡街上。")
	for x in range(court.position.x + 1, court.end.x, 3):
		land.tree(x, court.position.y - 2, 11, land.rng.randf_range(3.3, 4.6))
	for y in range(court.position.y - 1, court.end.y, 4):
		land.tree(court.position.x - 2, y, 10, 4.1)
		land.tree(court.end.x + 1, y - 1, 9, 3.6)


## 将旧院落的家具类型解释为真实立体器物。沿用建筑占地和朝向，装饰图不承担碰撞。
static func _fit_out(land: District) -> void:
	const FURNITURE := ["study_desk", "scroll_shelf", "study_desk", "scroll_shelf", "counter",
		"herbs", "lamp", "tomb", "brazier"]
	const INTERIOR := ["table", "table", "table", "counter", "counter", "screen", "study_desk", "scroll_shelf", "lamp"]
	var retained: Array[District.Prop] = []
	for piece in land.objects:
		var kind := ""
		match piece.sheet:
			"furnishings": kind = FURNITURE[piece.index]
			"han_interior": kind = INTERIOR[piece.index]
			"cloisters":
				if piece.index == 7:
					kind = "gong"
				elif piece.index == 8:
					kind = "notice"
				elif piece.index == 6:
					kind = "pavilion"
		if kind.is_empty():
			retained.append(piece)
			continue
		var area := piece.footprint
		if not area.has_area():
			area = Rect2i(Grid.cell(piece.anchor), Vector2i.ONE)
		land.landmark(kind, area, false, piece.index)
	land.objects = retained
