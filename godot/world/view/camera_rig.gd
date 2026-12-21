extends Camera2D
## The player sees one neighborhood. Bounds for zoom are deliberate: an
## overview belongs to the authoring tools, never to the live camera.
const Grid = preload("res://world/grid.gd")
const Iso = preload("res://world/iso.gd")
const DEFAULT_ZOOM := 1.34
const MIN_ZOOM := 1.15
const MAX_ZOOM := 1.70
const BIAS := Vector2(0, -36)

var user_zoom := DEFAULT_ZOOM
var directed := false:
	set(value):
		if directed != value:
			_velocity = Vector2.ZERO
			_lens_rate = 0.0
		directed = value
var impact_scale := 1.0
var _velocity := Vector2.ZERO
var _lens_rate := 0.0
var _size := Vector2(1440, 810)
var _focus := Vector2.ZERO
var _in_scene := false


func snap(point: Vector2, viewport_size: Vector2) -> void:
	_size = viewport_size
	_velocity = Vector2.ZERO
	_lens_rate = 0.0
	zoom = Vector2.ONE * user_zoom
	position = Iso.project(point) + BIAS
	force_update_scroll()


## 临界阻尼解析积分。滚轮只改变目标，反向滚动和松键时保留已有速度。
## 手动平移时仍允许连续变焦。导播接管时每帧只由一条轨道写入镜头。
func track(point: Vector2, delta: float, free_pan: bool = false) -> void:
	if directed:
		return
	var desired := minf(MAX_ZOOM, user_zoom * 1.12) if _in_scene else user_zoom
	_zoom_to(desired, delta, 13.0 if _in_scene else 20.0)
	if free_pan:
		_velocity = Vector2.ZERO
	else:
		_follow(_focus if _in_scene else Iso.project(point) + BIAS, delta, 11.0 if _in_scene else 22.0)
	force_update_scroll()


func _follow(to: Vector2, delta: float, response: float) -> void:
	var shift := position - to
	var coupling := (_velocity + shift * response) * delta
	var attenuation := exp(-response * delta)
	_velocity = (_velocity - coupling * response) * attenuation
	position = to + (shift + coupling) * attenuation
	if position.distance_squared_to(to) < 0.0001 and _velocity.length_squared() < 0.01:
		position = to
		_velocity = Vector2.ZERO


func _zoom_to(target: float, delta: float, response: float) -> void:
	var error := zoom.x - target
	if absf(error) <= 0.000001 and absf(_lens_rate) < 0.00001:
		return
	var coupling := (_lens_rate + error * response) * delta
	var attenuation := exp(-response * delta)
	_lens_rate = (_lens_rate - response * coupling) * attenuation
	var amount := target + (error + coupling) * attenuation
	if absf(amount - target) < 0.00001 and absf(_lens_rate) < 0.0002:
		amount = target
		_lens_rate = 0.0
	zoom = Vector2.ONE * amount


func focus(point: Vector2) -> void:
	_focus = Iso.project(point) + Vector2(0, 66)
	_in_scene = true


func release() -> void:
	_in_scene = false


func scroll(steps: int) -> void:
	user_zoom = clampf(user_zoom + steps * 0.075, MIN_ZOOM, MAX_ZOOM)


func area() -> Rect2:
	var half := _size * 0.5 / zoom
	var radius := Iso.unproject(half).x
	var center := Iso.unproject(position)
	return Rect2(center - Vector2.ONE * radius, Vector2.ONE * 2 * radius)


func projected_area() -> Rect2:
	var extent := _size / zoom
	return Rect2(position - extent * 0.5, extent)


func project(point: Vector2) -> Vector2:
	return project_iso(Iso.project(point))


func project_iso(canvas_point: Vector2) -> Vector2:
	return (canvas_point - position) * zoom + _size * 0.5


func from_screen(point: Vector2) -> Vector2:
	return Iso.unproject((point - _size * 0.5) / zoom + position)
