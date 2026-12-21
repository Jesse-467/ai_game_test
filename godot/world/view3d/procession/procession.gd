@tool
extends Node3D
## 鸿都门车驾。只在 T4 的 T4_CHARIOT 与 T4_HALT 两个对白段出现。
## 此层不处理输入、不暂停地图、不持有剧情回调，不改变玩家与行人的真实位置。
const District = preload("res://world/district.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Art = preload("res://art/art_library.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const Approach = preload("res://world/view3d/procession/approach.gd")
const Coach = preload("res://world/view3d/procession/coach.gd")
const Team = preload("res://world/view3d/procession/team.gd")

var _land: District
var _road: Approach
var _mats: Materials
var _art: Art
var _coach: Coach
var _team: Team
var _eligible := false
var _last_time := -INF
var _idle_step := -1


func build(land: District, mats: Materials, art: Art) -> void:
	_reset()
	var route := Approach.new()
	if not route.plan(land):
		return
	_land = land
	_road = route
	_mats = mats
	_art = art


func _equip() -> void:
	var kit := Workshop.new(_mats)
	_coach = Coach.new()
	_coach.name = "ImperialCart"
	add_child(_coach)
	_coach.build(kit, _mats)
	_team = Team.new()
	_team.name = "DriverAndPair"
	add_child(_team)
	_team.build(kit, _art)
	kit.flush()


func _reset() -> void:
	hide()
	_eligible = false
	_land = null
	_road = null
	_mats = null
	_art = null
	_coach = null
	_team = null
	_last_time = -INF
	_idle_step = -1
	for child in get_children():
		remove_child(child)
		child.queue_free()


func sync(flags: Dictionary) -> void:
	if not _road:
		return
	if flags.get("FLAG_T4_CAI_ESCORT", false) or flags.get("FLAG_T4_CAI_GALLERY", false) \
			or flags.get("FLAG_T4_CAI_MET", false):
		_reset()
		return
	_eligible = flags.get("FLAG_T4_XIAOQI_JOINED", false)
	# 萧七同行时准备网格，分镜首拍不再分配。已完成的旧进度不加载车辆。
	if _eligible and not _coach:
		_equip()
	elif not _eligible:
		_leave()


func cue(part: String) -> void:
	if not _road or not _eligible:
		return
	match part:
		"T4_CHARIOT":
			_road.call_out()
		"T4_HALT":
			_road.brake()
		_:
			_leave()
			return
	_idle_step = -1
	_place()
	show()


func _leave() -> void:
	_road.phase = Approach.Phase.IDLE
	_last_time = -INF
	_idle_step = -1
	hide()


## 逻辑像素范围仅给舞台暂避沿途市民与动物，离开分镜即交还街景。
func lane() -> Rect2:
	if _road and _road.phase != Approach.Phase.IDLE:
		return _road.lane
	return Rect2()


func advance(delta: float, time: float, area: Rect2) -> void:
	if not _road or _road.phase == Approach.Phase.IDLE:
		return
	if time != _last_time:
		_road.advance(delta)
		_last_time = time
	if not area.intersects(_road.lane):
		_idle_step = -1
		hide()
		return
	if not visible:
		show()
	var end := Approach.SETTLE if _road.phase == Approach.Phase.HALT else Approach.RUN
	if _road.elapsed >= end:
		# 阅读或考虑选项时仅需偶尔切换低头帧。奔驰与勒停仍按每帧行程计算。
		var step := floori(_road.elapsed * 8.0)
		if _idle_step == step:
			return
		_idle_step = step
	_place()


func _place() -> void:
	_coach.move(_land, _road)
	_team.update_team(_land, _road, _coach.driver_foot())


## 御者头顶跟随车架实际颠簸，投影给导演的呼喝标记。
func caller_head() -> Vector3:
	return _team.caller_head() if _team and is_visible_in_tree() else Vector3.INF
