@tool
extends Node3D
## 颍川泮池。取地标所在水面和实际跨水的桥身分湾，桥板与驳岸靠深度自然遮挡。
## 仅推进三维表演，不产生碰撞体、角色名签、存档记录或互动点。

const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Space = preload("res://world/view3d/space3d.gd")
const PondRun = preload("res://fauna/pond_run.gd")
const Koi = preload("res://fauna/koi_mesh.gd")
const SKIN := preload("res://world/view3d/shaders/koi.gdshader")

var _shoals: Array[PondRun] = []
var _fish: MultiMeshInstance3D


func build(district: District) -> void:
	_shoals.clear()
	if is_instance_valid(_fish):
		remove_child(_fish)
		_fish.queue_free()
		_fish = null
	if district.id != "yingchuan_academy" or district.river_cells.is_empty():
		return
	for mark in district.marks:
		if mark.name != "泮池" or not mark.text.contains("锦鲤"):
			continue
		var water := _basin(district, mark.cell)
		if water.has_area():
			_stock(district, water, mark.cell)
		return


func advance(delta: float) -> void:
	if _shoals.is_empty():
		return
	var elapsed := clampf(delta, 0.0, 0.10)
	for shoal in _shoals:
		shoal.advance(elapsed, _fish.multimesh)


## 从桥心向上下游逐行取同一水道的交集。桥下查铺板前的河床，不以可走路面推测水域。
static func _basin(district: District, anchor: Vector2i) -> Rect2i:
	var water := {}
	for cell in district.river_cells:
		if district.bed(cell) == District.Surface.WATER:
			water[cell] = true
	if not water.has(anchor):
		return Rect2i()
	var north := anchor.y
	var south := anchor.y
	while water.has(Vector2i(anchor.x, north - 1)):
		north -= 1
	while water.has(Vector2i(anchor.x, south + 1)):
		south += 1
	var west := Grid.BOUNDS.position.x
	var east := Grid.BOUNDS.end.x - 1
	for z in range(north, south + 1):
		var start := anchor.x
		var end := anchor.x
		while start > west and water.has(Vector2i(start - 1, z)):
			start -= 1
		while end < east and water.has(Vector2i(end + 1, z)):
			end += 1
		west = start
		east = end
	return Rect2i(west, north, east - west + 1, south - north + 1)


func _stock(district: District, water: Rect2i, anchor: Vector2i) -> void:
	var bridges: Array[Rect2i] = []
	for span in district.bridges:
		if span.size.y > span.size.x and span.intersects(water):
			bridges.append(span)
	bridges.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position.x < b.position.x)
	var total := 0
	var low := float(water.position.x)
	for i in bridges.size():
		var high := float(water.end.x)
		if i + 1 < bridges.size():
			high = (bridges[i].end.x + bridges[i + 1].position.x) * 0.5
		var bay := Rect2(low, water.position.y, high - low, water.size.y)
		var centre := bridges[i].has_point(anchor)
		var eastern := i > 0 and bridges[i - 1].has_point(anchor)
		var run := PondRun.new(bay, centre, eastern, total)
		if run.count() > 0:
			_shoals.append(run)
			total += run.count()
		low = high
	if total == 0:
		return
	_mount(water, total)
	advance(0.0)


func _mount(water: Rect2i, total: int) -> void:
	var material := ShaderMaterial.new()
	material.shader = SKIN
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = Koi.new().make()
	batch.instance_count = total
	_fish = MultiMeshInstance3D.new()
	_fish.name = "PondCarp"
	_fish.multimesh = batch
	_fish.material_override = material
	# 游程在水下，鱼鳍摆动也不超出本水面的固定边界，免逐帧重算包围盒。
	_fish.custom_aabb = AABB(Vector3(water.position.x, Space.RIVERBED, water.position.y),
			Vector3(water.size.x, Space.WATER_LEVEL - Space.RIVERBED, water.size.y))
	add_child(_fish)
