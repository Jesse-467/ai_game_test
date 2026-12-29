extends RefCounted
## No path queue or destination exists for the player. Direction comes from
## held buttons on this frame. Walking stops as soon as the player lets go.
const Grid = preload("res://world/grid.gd")
const Clearance = preload("res://world/foot_clearance.gd")
const Navigation = preload("res://world/navigation.gd")
const DEFAULT_SPEED := 108.0
const INTERACT_DISTANCE := 1.5 * Grid.TILE
const STRIDE_DISTANCE := 50.0
const FRAMES := 8

var position := Vector2.ZERO
var facing: int = Grid.Facing.SOUTH
var frame := 0
var stopped := true
var speed := DEFAULT_SPEED
var contained := false
var clearance := Clearance.new()

var _stride := 0.0
var _nav: Navigation
var _record: Dictionary


func arrive(position_state: Dictionary, navigation: Navigation) -> void:
	stop()
	_record = position_state
	_nav = navigation
	position = Vector2(position_state.x, position_state.y)
	if not _nav.can_stand(position):
		position = _nav.stand(Grid.cell(position))
	facing = position_state.get("facing", Grid.Facing.SOUTH)
	_capture()


func stop() -> void:
	frame = 0
	_stride = 0.0
	stopped = true


func tick(delta: float, screen_direction: Vector2, allowed: Callable = Callable()) -> void:
	contained = false
	if screen_direction.is_zero_approx():
		if not stopped:
			stop()
			_capture()
		return
	var before := position
	# HD-2D straight-north camera: WASD maps 1:1 to orthogonal logical axes.
	# 斜按键盘不会加速，摇杆轻推保留小步力度。没有方向输入时绝不继续滑行。
	var aim := screen_direction.limit_length()
	var offset := aim * speed * minf(delta, 0.05)
	if offset.x != 0.0:
		_advance(Vector2(offset.x, 0), allowed)
	if offset.y != 0.0:
		_advance(Vector2(0, offset.y), allowed)
	# 抵墙也允许朝按键方向转身，沿墙滑步则按真实位移选朝向。
	var motion := position - before
	facing = Grid.steady_facing(aim if motion.is_zero_approx() else motion, facing)
	_animate(motion)
	_capture()


func _advance(step: Vector2, allowed: Callable) -> void:
	var next := position + step
	var tile := Grid.cell(next)
	if allowed.is_valid() and tile != Grid.cell(position) and not allowed.call(tile):
		contained = true
		return
	if _fits(next):
		position = next
		return
	# 一帧的整步被脚点挡住时，仍可走完本方向余下的空隙。
	# 只缩短当前输入，不补侧向位移，不重复调用剧情许可。
	var amount := 0.0
	var limit := 1.0
	var length := step.length()
	while (limit - amount) * length > 0.25:
		var half := (amount + limit) * 0.5
		if _fits(position + step * half):
			amount = half
		else:
			limit = half
	position += step * amount


func _fits(next: Vector2) -> bool:
	return _nav.can_stand(next) and clearance.admits(position, next)


func _animate(displacement: Vector2) -> void:
	stopped = displacement.is_zero_approx()
	if stopped:
		stop()
		return
	_stride = fposmod(_stride + displacement.length() / STRIDE_DISTANCE, 1.0)
	frame = floori(_stride * FRAMES)


func _capture() -> void:
	_record.x = position.x
	_record.y = position.y
	_record.facing = facing
	_record.walkFrame = frame
	_record.animTimer = _stride


static func input_axes() -> Vector2:
	var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	x -= int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	y -= int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x, y)
