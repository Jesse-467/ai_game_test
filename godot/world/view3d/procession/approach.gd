@tool
extends RefCounted
## 车马沿朱雀大街由北向南。测量直道只读已完成的街道蓝图，严禁借演出改通行格。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")

const SITE := "t4_cai_yong"
const REAR := 3.0
const FIRST_STEP := 2
const ROAD_LENGTH := 10
const CAUTION_GAP := 3.29
const STOP_GAP := 2.27
const RUN := 1.182
const STOP := 0.457
const SETTLE := 0.635

enum Phase { IDLE, APPROACH, HALT }
var phase := Phase.IDLE
var lane := Rect2()
var origin := Vector3.ZERO
var travel := 0.0
var velocity := 0.0
var elapsed := 0.0
var pull := 0.0
var rebound := 0.0
var _warning := 0.0
var _halt := 0.0
var _at_brake := 0.0
var _tangent := 0.0


func plan(district: District) -> bool:
	if district.id != "luoyang" or district.season != "T4":
		return false
	var center := district.point(SITE)
	if not Grid.BOUNDS.has_point(center):
		return false
	var available := 0
	for depth in range(FIRST_STEP, ROAD_LENGTH + 1):
		if not _row_is_open(district, center + Vector2i.UP * depth):
			break
		available = depth
	# 后舆尾沿必须在路段之内。若重绘地图后不足两步，只保留对白。
	var distance := float(available) - REAR
	if distance < CAUTION_GAP + 1.5:
		return false
	origin = Space.tile_center(center) + Vector3.FORWARD * distance
	_warning = distance - CAUTION_GAP
	_halt = distance - STOP_GAP
	var road := Rect2i(center + Vector2i(-1, -available), Vector2i(3, available - FIRST_STEP + 1))
	lane = Grid.bounds(road).grow(Grid.TILE * 0.379)
	return true


func _row_is_open(district: District, center: Vector2i) -> bool:
	for i in range(-1, 2):
		var point := center + Vector2i(i, 0)
		if not Grid.BOUNDS.has_point(point) or district.blocked[Grid.index(point)]:
			return false
		if district.surface(point) != District.Surface.PATH:
			return false
	return true


func call_out() -> void:
	if phase != Phase.IDLE:
		return
	phase = Phase.APPROACH
	travel = 0.0
	velocity = 2.0 * _warning / RUN
	pull = 0.0
	rebound = 0.0
	elapsed = 0.0


func brake() -> void:
	if phase == Phase.HALT:
		return
	# 续演可直接从勒车这句开始，不重播车队冲入的镜头。
	_at_brake = _warning if phase == Phase.IDLE else travel
	var speed := 0.0 if phase == Phase.IDLE else velocity
	_tangent = minf(speed * STOP, 2.72 * (_halt - _at_brake))
	phase = Phase.HALT
	elapsed = 0.0
	_hold(0.0)


func advance(seconds: float) -> void:
	if phase == Phase.IDLE:
		return
	elapsed += seconds
	if phase == Phase.APPROACH:
		# 在玩家读完话、选择相助前，前蹄始终停在警戒线以北。
		var left := 1.0 - minf(1.0, elapsed / RUN)
		travel = _warning * (1.0 - left * left)
		velocity = 2.0 * _warning * left / RUN
	else:
		_hold(elapsed)


func _hold(t: float) -> void:
	# 用进入本拍时的实际位置和速度接续，不因快读、停留或续演而瞬移。
	var u := clampf(t / STOP, 0.0, 1.0)
	var span := _halt - _at_brake
	travel = _at_brake + span * u * u * (3.0 - 2.0 * u) + _tangent * u * (1.0 - u) * (1.0 - u)
	velocity = maxf(0.0, (6.0 * span * u * (1.0 - u) + _tangent * (1.0 - 4.0 * u + 3.0 * u * u)) / STOP)
	pull = smoothstep(0.099, 0.377, t) * (1.0 - 0.687 * smoothstep(0.452, SETTLE, t))
	rebound = sin(PI * smoothstep(0.227, SETTLE, t))


func axle_travel() -> float:
	# 车轮比前蹄稍迟停稳，最后只保留车厢的小幅回摆。
	return travel - minf(0.062, velocity * 0.012) + 0.077 * rebound
