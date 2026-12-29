@tool
extends RefCounted
## 正门、两侧墙和室内地席都取自 Hall.floor_area。屋顶收起时保留实心门柱与地槛。
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Stock = preload("res://world/view3d/pixel_materials.gd")
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Inlay = preload("res://world/view3d/interiors/inlay.gd")
const Joinery = preload("res://world/view3d/woodcraft.gd")
const WALL_HEIGHT := 2.51
const MEDICAL := ["pharmacy", "infirmary"]
const PUBLIC := ["constable", "office"]
const LECTURE := ["study", "library", "lecture", "scriptorium"]


static func fit(parent: Node3D, hall: District.Hall, mats: Stock, craft: Joinery) -> Node3D:
	var kit := Kit.new(mats)
	var area := hall.floor_area
	var span := Vector2(area.size)
	var aim := Space.rect_center(area, Space.surface_y(District.Surface.BOARD))
	var opening := hall.entrance()
	var gate := Space.rect_center(opening).x - aim.x
	var gate_width := float(opening.size.x)
	var inside := Node3D.new()
	inside.position = aim
	parent.add_child(inside)
	var roof := Node3D.new()
	roof.position = aim
	parent.add_child(roof)
	var back := -span.y * 0.5 + 0.2
	var front := span.y * 0.5 - 0.5
	var wall := "adobe" if hall.kind in ["farm", "station"] else "plaster_wall"
	# 北面为内景背景；屋檐和东西两侧遮挡只随各自的立面淡出。
	kit.box(inside, Vector3(0, WALL_HEIGHT * 0.5, back), Vector3(span.x, WALL_HEIGHT, 0.32), wall)
	craft.hall_wall(inside, Vector3(0, 0, back + 0.18), span.x - 0.8, WALL_HEIGHT - 0.03)
	for side: float in [-1.0, 1.0]:
		var outer := side * (span.x - 1) * 0.5
		var wing := Node3D.new()
		wing.position = aim + Vector3.RIGHT * outer
		parent.add_child(wing)
		_flank(wing, kit, side, span.y, wall)
		var jamb := gate + side * (gate_width * 0.5 + 0.157)
		var point := Vector3(jamb, 0, front)
		var pier := Node3D.new()
		pier.position = aim + point
		parent.add_child(pier)
		craft.pillar(pier, Vector3.ZERO, WALL_HEIGHT, 0.134)
		kit.box(pier, Vector3(side * 0.266, 2.176, 0), Vector3(0.693, 0.132, 0.186), "wood_dark")
		craft.lamp(pier, Vector3(side * 0.498, 2.155, 0), 0.86)
		var bay := absf(outer - jamb)
		if bay > 0.2:
			_facade(roof, kit, craft, Vector3((jamb + outer) * 0.5, 0, front), bay, wall, hall.kind)
	kit.box(roof, Vector3(gate, 2.36, front), Vector3(gate_width + 0.65, 0.298, 0.396), "cloud_lintel")
	kit.box(roof, Vector3(gate, 2.126, front), Vector3(gate_width, 0.148, 0.32), "carved_red")
	var badge := _emblem(hall.kind)
	if not badge.is_empty():
		for side: float in [-1, 1]:
			var at := Vector3(gate + side * (gate_width * 0.5 + 0.168), 1.713, front + 0.22)
			Inlay.hang(roof, mats, at, Vector2(0.405, 1.042), badge)
	var runner := Node3D.new()
	runner.position = aim
	parent.add_child(runner)
	_aisle(runner, kit, hall.kind, span, gate)
	kit.flush()
	return roof


static func _flank(wing: Node3D, kit: Kit, side: float, depth: float, wall: String) -> void:
	kit.box(wing, Vector3.UP * WALL_HEIGHT * 0.5, Vector3(0.328, WALL_HEIGHT, depth), wall)
	kit.box(wing, Vector3.UP * 0.335, Vector3(0.454, 0.67, depth), "wood_dark")
	kit.box(wing, Vector3.UP * 0.684, Vector3(0.49, 0.067, depth), "carved_red")
	var bays := maxi(2, roundi(depth / 3.34))
	for i in bays:
		var z := depth * ((i + 0.5) / bays - 0.5)
		var span := depth / bays * 0.57
		var window := Vector3(0, 1.468, z)
		kit.box(wing, window, Vector3(0.384, 1.218, span + 0.158), "wood_dark")
		kit.box(wing, window, Vector3(0.412, 1.097, span), "lattice")
		if i > 0:
			var post := Vector3(-0.134 * side, WALL_HEIGHT * 0.5, z - depth * 0.5 / bays)
			kit.box(wing, post, Vector3(0.246, WALL_HEIGHT, 0.234), "carved_red")


static func _facade(parent: Node3D, kit: Kit, craft: Joinery, base: Vector3,
		width: float, wall: String, kind: String) -> void:
	kit.box(parent, base + Vector3.UP * WALL_HEIGHT * 0.5, Vector3(width, WALL_HEIGHT, 0.242), wall)
	kit.box(parent, base + Vector3.UP * 0.431, Vector3(width, 0.862, 0.311), "wood_dark")
	kit.box(parent, base + Vector3.UP * 0.839, Vector3(width, 0.104, 0.387), "carved_red")
	kit.box(parent, base + Vector3.UP * 2.34, Vector3(width, 0.238, 0.401), "cloud_lintel")
	if width < 1.16:
		return
	var count := maxi(1, roundi(width / 3.2))
	var bay := width / count
	for i in count:
		var center := base + Vector3((i + 0.5 - count * 0.5) * bay, 1.521, 0.159)
		var size := minf(2.46, bay * 0.61)
		craft.window(parent, center, size, 0.916)
		if kind in PUBLIC:
			kit.box(parent, center + Vector3.BACK * 0.073, Vector3(size, 0.928, 0.052), "lattice")
		if i > 0:
			craft.pillar(parent, Vector3(center.x - bay * 0.5, 0, base.z + 0.145), WALL_HEIGHT, 0.122)


static func _emblem(kind: String) -> String:
	if kind in MEDICAL:
		return "medicine_drape"
	if kind in PUBLIC:
		return "bronze_tiger"
	if kind in ["inn", "tea"]:
		return "rice_banner"
	if kind in LECTURE:
		return "sunbird"
	return ""


static func _aisle(root: Node3D, kit: Kit, kind: String, size: Vector2, entry: float) -> void:
	# 贴地织物不占格，依主人的用途选纹。两侧各留出一人可见的木板边缘。
	if kind == "farm":
		kit.film(root, Vector3(0, 0.008, 0), Vector2(2.53, 1.764), "parchment")
		return
	if kind not in LECTURE and kind not in PUBLIC and kind not in MEDICAL and kind != "tea":
		return
	var width := minf(size.x * 0.275, 3.51)
	var depth := size.y - 3.147
	var fabric := "woven_runner" if kind in LECTURE else "navy_silk"
	if kind in MEDICAL:
		fabric = "store_canvas"
	kit.box(root, Vector3(entry, 0.005, 0.28), Vector3(width, 0.009, depth), fabric)
	for side: float in [-1.0, 1.0]:
		kit.box(root, Vector3(entry + side * (width * 0.5 - 0.058), 0.013, 0.28), Vector3(0.041, 0.007, depth), "bronze")
		var end := 0.28 + side * (depth * 0.5 - 0.127)
		kit.box(root, Vector3(entry, 0.013, end), Vector3(width - 0.119, 0.007, 0.061), "grain")
	if kind in PUBLIC:
		var square := minf(width * 0.86, depth - 0.54)
		kit.film(root, Vector3(entry, 0.018, 0.28), Vector2.ONE * square, "phoenix_rug")
