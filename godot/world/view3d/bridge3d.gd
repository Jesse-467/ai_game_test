@tool
extends Node3D
## 桥面板、梁头和栏杆共用同一条拱线。需要坍塌的段落以桥梁本身为边界，
## 按玩家拉绳后的时间做独立刚体式下落。重访直接摆出毁损形态。
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")

const GRAVITY := 9.81
const PLANKS_PER_TILE := 3
const FALL_SECONDS := 1.35
var _stock: Materials
var _span: Rect2i
var _gap := Rect2i()
var _pieces: Array[Dictionary] = []
var _initialized := false
var _broken := false
var _elapsed := 0.0


func build(span: Rect2i, stock: Materials, breach: Dictionary, land: District) -> void:
	_stock = stock
	_span = span
	_gap = breach.get("gap", Rect2i())
	var horizontal := span.size.x >= span.size.y
	var length := span.size.x if horizontal else span.size.y
	var width := float(span.size.y if horizontal else span.size.x)
	position = Space.rect_center(span)
	if not horizontal:
		rotation.y = -PI / 2.0
	for i in length:
		var tile := span.position + (Vector2i.RIGHT if horizontal else Vector2i.DOWN) * i
		var falls := _gap.has_point(tile)
		var section := Node3D.new()
		var x := i - (length - 1) * 0.5
		section.position = Vector3(x, Space.deck_height((i + 0.5) / length), 0.0)
		add_child(section)
		_boards(section, i, length, width)
		_fence(section, i, length, width, land)
		if falls:
			var sign_x := -1.0 if x < 0.0 else 1.0
			var gap_length := maxi(_gap.size.x, _gap.size.y)
			_pieces.append({
				"node": section, "start": section.position, "delay": absf(x) * 0.07,
				"impulse": Vector3(-sign_x * 0.9, 0.9 + (i % 3) * 0.21, sin(i * 2.1) * 0.54),
				"spin": Vector3(sin(i) * 0.45, cos(i) * 0.54, sign_x * 1.2),
				"hangs": absf(x) >= (gap_length - 1) * 0.5
			})


func _boards(parent: Node3D, index: int, length: int, width: float) -> void:
	for plank in PLANKS_PER_TILE:
		var dx := float(plank) / PLANKS_PER_TILE
		var start := Space.deck_height((index + dx) / length)
		var end := Space.deck_height((index + dx + 1.0 / PLANKS_PER_TILE) / length)
		var lift := (start + end) * 0.5 - parent.position.y
		var x := dx + 0.5 / PLANKS_PER_TILE - 0.5
		var size := Vector3(1.0 / PLANKS_PER_TILE - 0.006, 0.11, width)
		var board := _box(parent, size, Vector3(x, lift - size.y * 0.5, 0), "wood_warm")
		board.rotation.z = atan2(end - start, size.x)
	for side: float in [-0.39, 0.39]:
		_box(parent, Vector3(1.01, 0.15, 0.17), Vector3(0, -0.16, width * side), "wood_dark")


## 只在临水侧装栏板，桥肩与旱地相连的一段仍可从侧面踏上。
func _bank_is_wet(land: District, index: int, side: float) -> bool:
	var horizontal := _span.size.x >= _span.size.y
	var shore: Vector2i
	if horizontal:
		shore = Vector2i(_span.position.x + index, _span.position.y - 1 if side < 0 else _span.end.y)
	else:
		# 南北向桥绕 Y 轴转了负九十度，局部正 Z 对应西岸。
		shore = Vector2i(_span.end.x if side < 0 else _span.position.x - 1, _span.position.y + index)
	return land.surface(shore) == District.Surface.WATER


func _fence(parent: Node3D, index: int, length: int, width: float, land: District) -> void:
	var y0 := Space.deck_height(index / float(length)) - parent.position.y
	var y1 := Space.deck_height((index + 1) / float(length)) - parent.position.y
	for side: float in [-1.0, 1.0]:
		if not _bank_is_wet(land, index, side):
			continue
		var z := (width * 0.5 - 0.11) * side
		var post_at := Vector3(-0.5, y0 + 0.375, z)
		_box(parent, Vector3(0.14, 0.75, 0.14), post_at, "carved")
		_box(parent, Vector3(0.18, 0.09, 0.18), post_at + Vector3.UP * 0.38, "bronze")
		for level: float in [0.32, 0.63]:
			var rail := _box(parent, Vector3(1.02, 0.08, 0.08),
				Vector3(0, (y0 + y1) * 0.5 + level, z), "wood_dark")
			rail.rotation.z = atan2(y1 - y0, 1)
		if index == length - 1 or not _bank_is_wet(land, index + 1, side):
			_box(parent, Vector3(0.14, 0.75, 0.14), Vector3(0.5, y1 + 0.375, z), "carved")


func sync(destroyed: bool) -> void:
	if _initialized and destroyed == _broken:
		return
	_broken = destroyed
	_elapsed = 0.0 if _initialized else FALL_SECONDS
	_initialized = true
	_pose()


func advance(delta: float) -> void:
	if not _broken or _elapsed >= FALL_SECONDS:
		return
	_elapsed = minf(FALL_SECONDS, _elapsed + delta)
	_pose()


func _pose() -> void:
	for piece in _pieces:
		var node: Node3D = piece.node
		node.visible = true
		var t := maxf(0.0, _elapsed - piece.delay) if _broken else 0.0
		if piece.hangs:
			var angle := signf(piece.start.x) * smoothstep(0, 0.6, t) * 1.13
			var hinge := Vector3.RIGHT * signf(piece.start.x) * 0.5
			node.rotation.z = angle
			node.position = piece.start + hinge - hinge.rotated(Vector3.BACK, angle)
		else:
			node.position = piece.start + piece.impulse * t + Vector3.DOWN * (GRAVITY * 0.5 * t * t)
			node.rotation = piece.spin * t
			node.visible = node.position.y > -1.1


func _box(parent: Node3D, size: Vector3, at: Vector3, material: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	part.mesh = shape
	part.position = at
	part.material_override = _stock.material(material)
	parent.add_child(part)
	return part
