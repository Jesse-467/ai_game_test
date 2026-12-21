@tool
extends Node3D
## 颍川的机关只读案情，不判定侦查成功。棋局与落子特写共用同一份交点数据。
const Stones = preload("res://core/go_diagram.gd")
const Kit = preload("res://world/view3d/contraptions/workshop.gd")
const Inlay = preload("res://world/view3d/interiors/inlay.gd")
const Stock = preload("res://world/view3d/pixel_materials.gd")

var _move: Node3D
var _dust: Node3D
var _lid: Node3D
var _bolt: Node3D
var _panels: Array[Node3D] = []


func build(feature: Dictionary, stock: Stock) -> void:
	var kit := Kit.new(stock)
	var span := Vector2(feature.area.size)
	set_meta(&"site", feature.site)
	match feature.kind:
		"chess_table": _chess(kit, span)
		"study_window": _sash(kit, span.x)
		"library_recess": _compartment(kit, span.x)
	kit.flush()


func sync(flags: Dictionary) -> void:
	if _move:
		_move.visible = flags.get("FLAG_T2_CHESS_SOLVED", false)
		return
	var disturbed: bool = flags.get("FLAG_T2_ACADEMY_ALERT", false)
	if _lid:
		_lid.visible = not disturbed
		_dust.visible = disturbed and not flags.get("CLUE_T2_MUSK", false)
	if _bolt:
		for index in _panels.size():
			_panels[index].rotation.y = (1.0 if index == 1 else -1.0) * (1.25 if disturbed else 0.0)
		_bolt.rotation.z = 0.62 if flags.get("CLUE_T2_BRASS", false) else 0.0


func _chess(kit: Kit, span: Vector2) -> void:
	var w := span.x - 0.16
	var d := span.y - 0.14
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * w * 0.332, 0, 0)
		kit.box(self, base + Vector3.UP * 0.075, Vector3(0.43, 0.15, d * 0.85), "mountain_slate")
		kit.box(self, base + Vector3.UP * 0.355, Vector3(0.315, 0.41, d * 0.66), "stone_coping")
		kit.box(self, base + Vector3.UP * 0.597, Vector3(0.42, 0.09, d * 0.85), "stone_wall")
	kit.box(self, Vector3.UP * 0.721, Vector3(w, 0.16, d), "stone_coping")
	kit.box(self, Vector3.UP * 0.745, Vector3(w + 0.016, 0.021, d + 0.016), "mountain_slate")
	var edge := minf(d - 0.19, w * 0.62)
	kit.box(self, Vector3.UP * 0.843, Vector3(edge, 0.084, edge), "wood_warm")
	kit.film(self, Vector3.UP * 0.89, Vector2.ONE * edge, "go_wood")
	var pitch := edge * 0.886 / (Stones.SIZE - 1)
	var half := pitch * (Stones.SIZE - 1) * 0.5
	var corner := Vector3(-half, 0.898, -half)
	for i in Stones.SIZE:
		kit.box(self, corner + Vector3(i * pitch, 0, half), Vector3(0.014, 0.009, half * 2.0), "wood_dark")
		kit.box(self, corner + Vector3(half, 0, i * pitch), Vector3(half * 2.0, 0.009, 0.014), "wood_dark")
	for point in Stones.HOSHI:
		kit.drum(self, corner + _at(point, pitch), 0.039, 0.016, "dark_ink")
	for point in Stones.LIGHT:
		_stone(kit, self, corner + _at(point, pitch), pitch, true)
	for point in Stones.DARK:
		_stone(kit, self, corner + _at(point, pitch), pitch, false)
	_move = Node3D.new()
	add_child(_move)
	_stone(kit, _move, corner + _at(Stones.LINK, pitch), pitch, false)
	for side: float in [-1.0, 1.0]:
		var cup := Vector3(w * 0.39 * side, 0.813, side * d * 0.28)
		kit.drum(self, cup, 0.285, 0.027, "pottery")
		kit.drum(self, cup + Vector3.UP * 0.067, 0.191, 0.116, "celadon")
		kit.drum(self, cup + Vector3.UP * 0.126, 0.157, 0.012, "bronze")
		var bowl := Vector3(0.389 * w * side, 0.895, side * d * -0.205)
		kit.bead(self, bowl, Vector3(0.398, 0.229, 0.398), "wood_dark")
		kit.band(self, bowl + Vector3.UP * 0.068, 0.367, 0.045, "wood_warm")
		for i in 8:
			var tint := "linen" if side < 0 else "dark_ink"
			kit.bead(self, bowl + Vector3(sin(i * 2.37) * 0.093, 0.099, cos(i * 2.37) * 0.093),
				Vector3(0.081, 0.049, 0.081), tint)


static func _at(point: Vector2i, pitch: float) -> Vector3:
	return Vector3(point.x, 0, point.y) * pitch


static func _stone(kit: Kit, parent: Node3D, at: Vector3, pitch: float, ivory: bool) -> void:
	var spot := at + Vector3.UP * pitch * 0.158
	kit.bead(parent, spot, Vector3(0.89, 0.369, 0.89) * pitch, "go_white" if ivory else "go_black")


func _sash(kit: Kit, width: float) -> void:
	var frame := Vector3(0, 1.422, -0.714)
	var opening := width - 0.23
	var height := 1.37
	kit.box(self, frame + Vector3.DOWN * 1.026, Vector3(width - 0.05, 0.8, 0.365), "carved_red")
	Inlay.hang(self, kit.materials, frame, Vector2(opening, height), "bamboo_view")
	for side: float in [-1.0, 1.0]:
		var x := side * opening * 0.5
		kit.box(self, frame + Vector3(x, 0, 0), Vector3(0.106, height + 0.118, 0.236), "wood_dark")
		kit.box(self, frame + Vector3(0, side * height * 0.5, 0.04), Vector3(width, 0.113, 0.32), "wood_dark")
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = frame + Vector3(x, 0.0, 0.13)
		_panels.append(pivot)
		var leaf := Vector3(-x * 0.5, 0, 0)
		kit.box(pivot, leaf, Vector3(absf(x) - 0.025, height - 0.119, 0.084), "lattice")
		for hinge: float in [-0.44, 0.44]:
			kit.drum(pivot, Vector3(0, hinge, 0), 0.122, 0.119, "bronze")
		kit.box(pivot, leaf + Vector3(-x * 0.44, 0, 0), Vector3(0.064, height - 0.117, 0.105), "carved")
	var sill := frame + Vector3(0, -height * 0.5 - 0.048, 0.303)
	kit.box(self, sill, Vector3(width - 0.038, 0.123, 0.708), "wood_warm")
	_bolt = Node3D.new()
	add_child(_bolt)
	_bolt.position = sill + Vector3(-0.29, 0.087, 0.169)
	kit.box(_bolt, Vector3.RIGHT * 0.159, Vector3(0.415, 0.057, 0.12), "bronze")
	for x: float in [0.0, 0.29]:
		kit.bead(_bolt, Vector3(x, 0.034, 0), Vector3.ONE * 0.082, "gold_trim")


func _compartment(kit: Kit, width: float) -> void:
	var w := width - 0.09
	kit.box(self, Vector3(0, 1.06, -0.332), Vector3(w, 2.12, 0.17), "wood_dark")
	for y: float in [0.109, 0.604, 1.412, 2.122]:
		kit.box(self, Vector3.UP * y, Vector3(w, 0.113, 0.826), "wood_warm")
	for ratio: float in [-0.485, -0.202, 0.202, 0.485]:
		kit.box(self, Vector3(w * ratio, 1.065, 0), Vector3(0.071, 2.13, 0.765), "carved_red")
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var center := Vector3(side * w * 0.344, 0.369 + row * 0.651, 0)
			kit.box(self, center, Vector3(w * 0.235, 0.399, 0.646), "bamboo_book" if row else "blue_brocade")
			kit.box(self, center, Vector3(w * 0.239, 0.064, 0.672), "wood_dark")
		for row in [0.36, 1.757]:
			var drawer := Vector3(w * side * 0.095, row, 0.062)
			kit.box(self, drawer, Vector3(w * 0.173, 0.365, 0.537), "carved_red")
			kit.band(self, drawer + Vector3.BACK * 0.295, 0.122, 0.021, "bronze", Vector3(PI * 0.5, 0, 0))
	var alcove := Vector3(0, 0.993, 0.32)
	_lid = Node3D.new()
	add_child(_lid)
	kit.box(_lid, alcove, Vector3(w * 0.358, 0.648, 0.073), "carved_red")
	kit.band(_lid, alcove + Vector3.BACK * 0.05, 0.167, 0.027, "bronze", Vector3(PI * 0.5, 0, 0))
	_dust = Node3D.new()
	add_child(_dust)
	for i in 11:
		var crumb := Vector3(0.135 + sin(i * 2.47) * 0.18, 0.67, 0.204 + cos(i * 1.893) * 0.125)
		kit.bead(_dust, crumb, Vector3(0.052, 0.022, 0.038), "linen" if i % 3 else "grain")
