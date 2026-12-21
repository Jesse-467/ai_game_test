@tool
extends Node3D
## WorldStage3D 的机关表现层。仅消费蓝图、相机可见范围与剧情状态，不参与交互和碰撞。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const CameraRig = preload("res://world/view3d/camera_rig3d.gd")
const Piece = preload("res://world/view3d/contraptions/piece.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Schedule = preload("res://world/view3d/contraptions/schedule.gd")
const Scree = preload("res://world/view3d/contraptions/scree.gd")
const Curtain = preload("res://world/view3d/contraptions/oil_curtain.gd")

var _parts: Array[Piece] = []
var _drivers: Array[Piece] = []
var _plans: Dictionary = {}
var _cued := {}


func _init() -> void:
	_parts.make_read_only()


## 同一地区共用这份只读列表。视线层可按部件的 site 登记命中。
func parts() -> Array[Piece]:
	return _parts


func build(district: District, mats: Materials) -> void:
	_drivers.clear()
	_cued.clear()
	for previous in _parts:
		remove_child(previous)
		previous.queue_free()
	_parts = []
	_plans = Schedule.for_district(district)
	if not _plans.is_empty():
		_mount(district, mats)
	_parts.make_read_only()


func _mount(district: District, mats: Materials) -> void:
	var stock := Workshop.new(mats)
	for feature in district.landmarks:
		var kind: String = feature.kind
		if kind.begins_with("rig_"):
			_place(district, feature, stock)
	# 角色附近的链与车队石影不登记为地标，保留原人物和交互脚点。
	for site: String in Schedule.BESIDE_CAST:
		if not _plans.has(site):
			continue
		var local: Rect2i = Schedule.BESIDE_CAST[site]
		var area := Rect2i(district.point(site) + local.position, local.size)
		_place(district, {"kind": "rig_" + site, "area": area}, stock)
	stock.flush()


func _place(district: District, feature: Dictionary, stock: Workshop) -> void:
	var site := String(feature.kind).trim_prefix("rig_")
	var plan: Dictionary = _plans.get(site, {})
	var cells: Rect2i = feature.area
	if plan.is_empty() or not cells.has_area() or not Grid.BOUNDS.encloses(cells):
		return
	if not Grid.BOUNDS.has_point(district.point(site)):
		return
	var maker: Script = plan.model
	var part: Piece = maker.new()
	part.assemble(district, feature, plan.flag, stock)
	_parts.append(part)
	add_child(part)


func sync(flags: Dictionary) -> void:
	_drivers.clear()
	for part in _parts:
		var plan: Dictionary = _plans[part.site]
		var available := Schedule.available(plan, flags)
		var retired := Schedule.retired(plan, flags)
		var done := _completed(part, flags)
		if part.sync(available, done, retired):
			_drivers.append(part)


func _completed(part: Piece, flags: Dictionary) -> bool:
	# 老进度只有总闸记录时才用它还原；新进度始终以各自的铜扣为准。
	var all_four := part.site.begins_with("t4_bolt_") and bool(flags.get("FLAG_T4_XUSHU_TRAPS_OFF", false))
	var recorded := bool(flags.get(part.flag, all_four))
	if part is Curtain:
		part.refresh_seal(flags.get("FLAG_T2_BOCAI_DEFEATED", false), flags.get("CLUE_T2_OIL", false))
	elif part.site == "t3_rock" and part is Scree:
		part.spent(recorded and bool(flags.get("FLAG_T3_CONVOY_WON", false)))
	elif part.site == "t3_convoy":
		# 石影只跟对白首拍走。胜战、读档、战后刷新都不能自行补演。
		if recorded or part.stage == Piece.Stage.DONE:
			_cued.erase(part.site)
		return _cued.has(part.site)
	return recorded or _cued.has(part.site)


## 导演只传对白分段名。首拍发生的动作不必等到整段说完才开始。
func cue(scene_part: String) -> void:
	if scene_part in [Curtain.OPEN, Curtain.CLOSE]:
		# 查看只改变草帘高度，不能进入一次性动作队列或把选择当成点火。
		for part in _parts:
			if part is Curtain:
				part.inspect_cloth(scene_part == Curtain.OPEN)
				if part.moving() and not _drivers.has(part):
					_drivers.append(part)
		return
	var site: String = Schedule.CUES.get(scene_part, "")
	if site.is_empty() or _cued.has(site):
		return
	for part in _parts:
		if part.site != site or not part.accepts_cue():
			continue
		_cued[site] = true
		if part.sync(true, true, false) and not _drivers.has(part):
			_drivers.append(part)


func advance(delta: float, time: float) -> void:
	if _drivers.is_empty() or not is_inside_tree():
		return
	var rig := get_viewport().get_camera_3d() as CameraRig
	var window := rig.area().grow(Grid.TILE * 2.5) if rig else Grid.bounds(Grid.BOUNDS)
	for i in range(_drivers.size() - 1, -1, -1):
		var part := _drivers[i]
		var in_view := window.intersects(part.bounds)
		if not in_view and part.stage != Piece.Stage.PLAYING:
			continue
		if not part.advance(delta, time, in_view):
			_drivers.remove_at(i)
