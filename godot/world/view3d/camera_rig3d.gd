extends Camera3D
## HD-2D telephoto perspective camera (36 deg pitch, FOV 30 deg, straight-north yaw).
## Preserves the exact public API expected by World, Labels, Director and FreeRoam,
## while performing true 3D unprojection and ray-plane ground picking.

const Grid = preload("res://world/grid.gd")
const Motion = preload("res://art/animation_library.gd")
const District = preload("res://world/district.gd")
const Space3D = preload("res://world/view3d/space3d.gd")

const MIN_ZOOM := 0.82
const MAX_ZOOM := 1.38
## 默认视角与遭遇战演出高度固定在滚轮可拉动范围正中 50%（约 8.4m 高、11.4m 后退，人物饱满、场景有纵深）。
const DEFAULT_ZOOM := (MIN_ZOOM + MAX_ZOOM) * 0.5
const PITCH_DEG := -36.0
const HIGH_HEIGHT := 11.2
const LOW_HEIGHT := 5.6
const HIGH_BACK := 15.2
const LOW_BACK := 7.6

var district: District:
	set(value):
		district = value
		_frustum.clear()
var user_zoom := DEFAULT_ZOOM
var zoom := Vector2.ONE * DEFAULT_ZOOM
var directed := false:
	set(value):
		if directed != value:
			_velocity = Vector2.ZERO
			_lens_rate = 0.0
		directed = value
var impact_scale := 1.0

## Logical 2D ground point (in 40px Grid space) that the 3D camera looks at.
var target_logical := Vector2.ZERO

var _velocity := Vector2.ZERO
var _lens_rate := 0.0
var _size := Vector2(1440, 810)
var _focus := Vector2.ZERO
var _in_scene := false
var _shake_px := Vector2.ZERO
var _frustum := PackedVector2Array()
var _coverage := Rect2()
var _viewport_size := Vector2.ZERO
var _applied_target := Vector2.INF
var _applied_zoom := 0.0
var _applied_shake := Vector2.INF


func _init() -> void:
	projection = PROJECTION_PERSPECTIVE
	fov = 30.0
	near = 0.25
	far = 220.0
	rotation_degrees = Vector3(PITCH_DEG, 0.0, 0.0)


func snap(point: Vector2, viewport_size: Vector2) -> void:
	_size = viewport_size
	_velocity = Vector2.ZERO
	_lens_rate = 0.0
	_shake_px = Vector2.ZERO
	zoom = Vector2.ONE * user_zoom
	target_logical = point
	_apply_transform()


func track(point: Vector2, delta: float, free_pan: bool = false) -> void:
	if directed:
		_apply_transform()
		return
	var desired := DEFAULT_ZOOM if _in_scene else user_zoom
	_zoom_to(desired, delta, 13.0 if _in_scene else 20.0)
	if free_pan:
		_velocity = Vector2.ZERO
	else:
		var goal := _focus if _in_scene else point
		_follow(goal, delta, 11.0 if _in_scene else 20.0)
	_apply_transform()


func set_directed(logical_target: Vector2, zoom_scale: float, shake_px: Vector2) -> void:
	target_logical = logical_target
	zoom = Vector2.ONE * clampf(zoom_scale, MIN_ZOOM, MAX_ZOOM)
	_shake_px = shake_px
	_apply_transform()


func clear_shake() -> void:
	_shake_px = Vector2.ZERO
	_apply_transform()


func force_update_scroll() -> void:
	_apply_transform()


func focus(point: Vector2) -> void:
	_focus = point + Vector2(0, 26)
	_in_scene = true


func release() -> void:
	_in_scene = false
	_shake_px = Vector2.ZERO


func scroll(steps: int) -> void:
	user_zoom = clampf(user_zoom + steps * 0.075, MIN_ZOOM, MAX_ZOOM)


## 取景框投到实际地面。可见性裁剪和舆图共享镜头的四个角点。
func view_footprint() -> PackedVector2Array:
	if not is_inside_tree():
		return PackedVector2Array()
	var extent := get_viewport().get_visible_rect().size
	if _frustum.is_empty() or _viewport_size != extent:
		_viewport_size = extent
		_frustum = PackedVector2Array([
			from_screen(Vector2.ZERO), from_screen(Vector2(extent.x, 0)),
			from_screen(extent), from_screen(Vector2(0, extent.y))
		])
		_coverage = Rect2(_frustum[0], Vector2.ZERO)
		for point in _frustum:
			_coverage = _coverage.expand(point)
	return _frustum


func area() -> Rect2:
	view_footprint()
	return _coverage


func project(logical_pos: Vector2, height: float = 0.0) -> Vector2:
	var pos3 := Space3D.to_3d(logical_pos, Space3D.ground_y(district, logical_pos) + height)
	if not is_inside_tree():
		return _size * 0.5
	if is_position_behind(pos3):
		return Vector2(-9999.0, -9999.0)
	return unproject_position(pos3)


## 返回当前 3D 视距下使 2D 导演演员（基准 71px）与 3D 纸片人（1.72m）屏幕高度完全一致的缩放比。
func actor_scale(logical_pos: Vector2 = Vector2.INF) -> float:
	if not is_inside_tree():
		return zoom.x * 1.8
	var at := logical_pos if logical_pos.is_finite() else target_logical
	var foot := project(at)
	var head := project(at, Motion.HERO_METRES)
	var px := absf(foot.y - head.y)
	if px < 12.0:
		return zoom.x * 1.8
	return clampf(px / Motion.ACTOR_HEIGHT, 0.9, 3.2)


func from_screen(screen_pos: Vector2) -> Vector2:
	if not is_inside_tree():
		return target_logical
	var origin := project_ray_origin(screen_pos)
	var normal := project_ray_normal(screen_pos)
	var plane := 0.0
	var logical := target_logical
	for pass_index in 3:
		var hit: Variant = Plane(Vector3.UP, plane).intersects_ray(origin, normal)
		if hit == null:
			break
		logical = Space3D.to_2d(hit as Vector3)
		var floor_level := Space3D.ground_y(district, logical)
		if is_equal_approx(plane, floor_level):
			break
		plane = floor_level
	return logical


func _follow(to: Vector2, delta: float, response: float) -> void:
	var shift := target_logical - to
	var coupling := (_velocity + shift * response) * delta
	var attenuation := exp(-response * delta)
	_velocity = (_velocity - coupling * response) * attenuation
	target_logical = to + (shift + coupling) * attenuation
	if target_logical.distance_squared_to(to) < 0.01 and _velocity.length_squared() < 0.05:
		target_logical = to
		_velocity = Vector2.ZERO


func _zoom_to(target: float, delta: float, response: float) -> void:
	var error := zoom.x - target
	if absf(error) <= 0.00001 and absf(_lens_rate) < 0.00001:
		return
	var coupling := (_lens_rate + error * response) * delta
	var attenuation := exp(-response * delta)
	_lens_rate = (_lens_rate - response * coupling) * attenuation
	var amount := target + (error + coupling) * attenuation
	if absf(amount - target) < 0.00005 and absf(_lens_rate) < 0.0002:
		amount = target
		_lens_rate = 0.0
	zoom = Vector2.ONE * amount


func _apply_transform() -> void:
	# 演出、取景、HUD 同帧可以读取同一相机。仅在真实位移、变焦或震动改变时使四角缓存失效。
	var shake := _shake_px * impact_scale
	if target_logical == _applied_target and zoom.x == _applied_zoom and shake == _applied_shake:
		return
	_applied_target = target_logical
	_applied_zoom = zoom.x
	_applied_shake = shake
	_frustum.clear()
	# 按滚轮可调区间线性插值相机高度：0% = 最高俯瞰，50% = 默认与遭遇战基准，100% = 最近特写。
	var t := clampf((zoom.x - MIN_ZOOM) / (MAX_ZOOM - MIN_ZOOM), 0.0, 1.0)
	var height := lerpf(HIGH_HEIGHT, LOW_HEIGHT, t)
	var back := lerpf(HIGH_BACK, LOW_BACK, t)
	var inv_z := 1.0 / maxf(0.5, zoom.x)
	var center := Space3D.to_3d(target_logical)
	position = center + Vector3(0.0, height, back)
	rotation_degrees = Vector3(PITCH_DEG, 0.0, 0.0)
	h_offset = shake.x * 0.014 * inv_z
	v_offset = -shake.y * 0.014 * inv_z
