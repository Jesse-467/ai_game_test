@tool
extends Node3D
## 每件机关同时有一份平常陈设和一组活动部件。只读外部的剧情标记。
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")

enum Stage { NEW, SEALED, WAITING, STILL, PLAYING, DONE }

var site: String
var flag: String
var bounds: Rect2
var passage: Rect2
var frame: Node3D
var mechanism: Node3D
var kit: Workshop
var stage := Stage.NEW
var duration := 0.85
var cycles := false
var variant := 0
## 模型自报整段动作的局部最高点，包含扬起的碎石、烟气、升起的棚顶等。
var peak_height := 1.5
var _elapsed := 0.0
var _clock := 0.0
var _sample_time := -INF


func assemble(source: District, feature: Dictionary, state_key: String, stock: Workshop) -> void:
	site = String(feature.kind).trim_prefix("rig_")
	flag = state_key
	kit = stock
	variant = feature.get("variant", 0)
	var tiles: Rect2i = feature.area
	name = "%s_%d_%d" % [site, tiles.position.x, tiles.position.y]
	bounds = Grid.bounds(tiles)
	for opening in source.passages:
		if opening.flag != state_key:
			continue
		var cells: Rect2i = tiles.intersection(opening.area)
		if cells.has_area():
			var size := Vector2(tiles.size)
			# 仅取相对占地的开口比例，通行由世界层负责。
			passage = Rect2(Vector2(cells.position - tiles.position) / size - Vector2.ONE * 0.5,
				Vector2(cells.size) / size)
			break
	var at := bounds.get_center()
	position = Space.to_3d(at, Space.ground_y(source, at))
	frame = pivot(self)
	mechanism = pivot(frame)
	mechanism.hide()
	var reference := model()
	# 模型部件按局部比例描述。改变蓝图占地时连同活动部件一起调整。
	frame.scale = Vector3(tiles.size.x / reference.x, 1.0, tiles.size.y / reference.y)
	# 在接收首次存档状态以前就确定零件的装配位置，供舞台采集遮挡包围盒。
	pose(0.0, 0.0)


func model() -> Vector2:
	return Vector2.ONE


## 仅用于镜头粗筛。切图后按实际占地和世界变换重取一次。
func display_bounds() -> AABB:
	var span := Space.to_3d(bounds.size, peak_height)
	var base := Vector3(-0.5 * span.x, 0, -0.5 * span.z)
	return global_transform * AABB(base, span).grow(0.045)


func pivot(parent: Node3D, at := Vector3.ZERO, angles := Vector3.ZERO) -> Node3D:
	var result := Node3D.new()
	result.position = at
	result.rotation = angles
	parent.add_child(result)
	return result


## 第一次同步、读档以及重新进入已完成地区，直接落在静态相位。
## 同一旗标的重复刷新不会重置动作进度。
func sync(open: bool, done: bool, retired: bool) -> bool:
	var requested := Stage.SEALED
	if open:
		requested = Stage.DONE if done else (Stage.STILL if retired else Stage.WAITING)
	if requested == stage or (stage == Stage.PLAYING and requested == Stage.DONE):
		return moving()
	mechanism.visible = open
	if requested == Stage.DONE and stage == Stage.WAITING:
		stage = Stage.PLAYING
		_elapsed = 0.0
		begin_change()
	else:
		stage = requested
	pose(1.0 if stage == Stage.DONE else 0.0, _clock)
	return moving()


func moving() -> bool:
	return stage == Stage.PLAYING or (stage == Stage.WAITING and cycles)


func accepts_cue() -> bool:
	return stage == Stage.WAITING


func advance(delta: float, time: float, in_view: bool) -> bool:
	if not in_view:
		# 当事动作发生在画外，直接留结果。镜头返回时不补播。
		if stage == Stage.PLAYING:
			stage = Stage.DONE
			pose(1.0, _clock)
		return moving()
	# 只积分镜头内经过的时间，暂停与远景都不补帧。
	if time != _sample_time:
		_clock += delta
		_sample_time = time
	var progress := 0.0
	if stage == Stage.PLAYING:
		_elapsed = minf(duration, _elapsed + delta)
		progress = _elapsed / duration
		if _elapsed >= duration:
			stage = Stage.DONE
	pose(progress, _clock)
	return moving()


func begin_change() -> void:
	pass


func pose(_progress: float, _time: float) -> void:
	pass
