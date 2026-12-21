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
	var aim := screen_direction.normalized()
	var offset := aim * speed * minf(delta, 0.05)
	if _can_step(position + Vector2(offset.x, 0), allowed):
		position.x += offset.x
	if _can_step(position + Vector2(0, offset.y), allowed):
		position.y += offset.y
	# 抵墙也允许朝按键方向转身，沿墙滑步则按真实位移选朝向。
	var motion := position - before
	facing = Grid.facing(screen_direction if motion.is_zero_approx() else motion, facing)
	_animate(motion)
	_capture()


func _can_step(next: Vector2, allowed: Callable) -> bool:
	if allowed.is_valid() and Grid.cell(next) != Grid.cell(position) and not allowed.call(Grid.cell(next)):
		contained = true
		return false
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
