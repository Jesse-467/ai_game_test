@tool
extends Node3D
## 一处可见燃点最多两批粒子和一片火舌。烟、火与余烬分别退去，禁止在通路上另设火源。
const Palette = preload("res://world/view3d/beacons/palette.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Grid = preload("res://world/grid.gd")
enum Kind { WALL, TOWER, STANDARD, STREET, LIBRARY, BEAM, QUIVER, CAMP, HAY }

## 烟升高度、烟径、火焰高度、横向风偏。零火焰表示只补烟或微火星。
const DIMENSIONS := {
	Kind.WALL: Vector4(3.46, 1.104, 0.973, 1.06),
	Kind.TOWER: Vector4(3.02, 1.018, 0.0, 0.624),
	Kind.STANDARD: Vector4(2.26, 0.584, 0.0, 0.875),
	Kind.STREET: Vector4(2.66, 0.879, 0.769, 0.759),
	Kind.LIBRARY: Vector4(1.996, 0.623, 0.0, 0.537),
	Kind.BEAM: Vector4(1.186, 0.586, 0.0, 0.399),
	Kind.QUIVER: Vector4(2.885, 0.87, 0.0, 0.756),
	Kind.CAMP: Vector4(1.795, 0.452, 0.0, 0.438),
	Kind.HAY: Vector4(3.849, 0.844, 2.68, 1.024),
}
const GLOW := Color("ffe59e")
const COAL := Color("e96d31")
const ASH := Color("ccbeb2")

var _kind: Kind
var _shape: Vector4
var _phase: float
var _step := 0.0
var _facing: Basis
var _bounds: Rect2
var _cloud: MultiMesh
var _flecks: MultiMesh
var _fire: MeshInstance3D
var _goal := 0.0
var _density := 0.0
var _flare := 0.0
var _settled := false
var _smoke := Color("726454")
var _started := false
var _last_frame := -1
var _last_time := -INF
var _clarity := 1.0


func build(paint: Palette, at: Vector3, kind: Kind, breeze: float) -> void:
	position = at
	_kind = kind
	_phase = fposmod(0.957 * at.x + 1.117 * at.z, TAU)
	_shape = DIMENSIONS[kind]
	_shape.x *= 0.947 + 0.139 * sin(_phase * 1.831)
	_shape.w *= breeze
	if kind == Kind.STREET:
		# 残垣间有明火、也有已灭的焦木。两侧原火盆仍由建筑层照管。
		_shape.z *= smoothstep(-0.44, 0.354, cos(_phase * 1.459))
		if _shape.z < 0.25:
			_shape.z = 0.0
	_facing = paint.facing
	if kind in [Kind.WALL, Kind.TOWER]:
		_smoke = Color("8b7062")
	elif kind == Kind.QUIVER:
		_smoke = Color("463d3a")
	elif kind in [Kind.BEAM, Kind.CAMP]:
		_smoke = Color("aa9c8b")
	var reach := absf(_shape.w) + _shape.y + 0.9
	var hull := AABB(Vector3(-reach, -0.25, -reach), Vector3(2 * reach, _shape.x + 2.2, 2 * reach))
	_bounds = Rect2(Space.to_2d(at), Vector2.ZERO).grow(Grid.TILE * (reach + _shape.x * 1.46))
	var thin := kind in [Kind.BEAM, Kind.STANDARD, Kind.CAMP]
	_cloud = Palette.batch(self, paint.puff, 4 if thin else 7, hull)
	_flecks = Palette.batch(self, paint.fleck, 4 if thin else 6, hull)
	if _shape.z > 0:
		_fire = paint.hearth(self, _phase, -0.11 * breeze)
	hide()


func sync(flags: Dictionary, weather: String) -> void:
	_goal = _intensity(flags, weather)
	if not _settled:
		_settled = true
		_density = _goal
		_flare = _goal
		_step = _phase
	if _goal == 0.0 and _density == 0.0:
		hide()


func _intensity(flags: Dictionary, weather: String) -> float:
	match _kind:
		Kind.WALL, Kind.TOWER, Kind.STANDARD:
			if weather != "siege":
				return 0.0
			return 0.27 if _kind == Kind.STANDARD else 1.0
		Kind.STREET:
			if flags.get("FLAG_T6_DECIDED", false):
				return 0.0
			return 0.146 if flags.get("FLAG_T6_FIRE_SAVED", false) else 0.91
		Kind.LIBRARY:
			return 0.0 if flags.get("CLUE_T6_BOOKS", false) or flags.get("FLAG_T6_FIRE_SAVED", false) else 0.659
		Kind.BEAM:
			if flags.get("FLAG_T6_CLEARED_RUBBLE", false) or flags.get("FLAG_T6_FIRE_SAVED", false):
				return 0.0
			return 0.14 if flags.get("CLUE_T6_WATER", false) else 0.346
		Kind.CAMP:
			return 0.37 if flags.get("FLAG_T6_DECIDED", false) and not flags.get("FLAG_T6_RUINS_DONE", false) else 0.0
		Kind.QUIVER:
			return 0.897 if flags.get("FLAG_T3_SUN_MET", false) and flags.get("FLAG_T3_WANCHENG_ARROWS_BURNED", false) \
				and not flags.get("FLAG_T3_WANCHENG_WON", false) else 0.0
	return 0.0


func active() -> bool:
	return _goal > 0.0 or _density > 0.0 or _flare > 0.0


func advance(delta: float, time: float, area: Rect2, eye: Vector3, focus: Vector3) -> void:
	if not _bounds.intersects(area):
		_density = _goal
		_flare = _goal
		_started = false
		if visible:
			hide()
		return
	if _started and time == _last_time:
		return
	_last_time = time
	_clarity = _unobstructed(eye, focus)
	_density = move_toward(_density, _goal, delta * (1.317 if _goal > _density else 0.514))
	_flare = move_toward(_flare, _goal, delta * 1.721)
	if not active():
		hide()
		return
	# 离镜无积时，近景更新上限 24Hz。火焰材质自身连续变化。
	var frame := floori(time * 24.0)
	_step += delta
	if frame == _last_frame and _started:
		return
	_last_frame = frame
	_started = true
	_refresh_fire()
	_refresh_smoke()
	_refresh_flecks()
	show()


## 镜头从烟柱后方看向人物时，让出脚至头顶的视线。远处屋后的烟仍照常升起。
func _unobstructed(eye: Vector3, focus: Vector3) -> float:
	if not eye.is_finite() or not focus.is_finite():
		return 1.0
	var at := global_position
	if at.z < focus.z - 0.28 or at.z > eye.z or eye.z <= focus.z:
		return 1.0
	var approach := clampf((at.z - focus.z) / (eye.z - focus.z), 0.0, 1.0)
	var lower := focus.lerp(eye, approach)
	var upper := (focus + Vector3.UP * 1.79).lerp(eye, approach)
	if lower.y > at.y + _shape.x + 0.555 or upper.y < at.y - 0.26:
		return 1.0
	var radius := 0.461 + 0.35 * _shape.y + absf(_shape.w) * 0.51
	return lerpf(0.137, 1.0, smoothstep(0.217, radius, absf(at.x - lower.x)))


func _refresh_fire() -> void:
	if not _fire:
		return
	_fire.visible = _flare > 0.152
	if _fire.visible:
		var h := _shape.z * _flare * _clarity
		_fire.scale = Vector3(h, h, h)
		_fire.position.y = 0.47 * h


func _refresh_smoke() -> void:
	for i in _cloud.instance_count:
		var lane := _phase + i * 2.371
		var age := fposmod(_step * (0.288 + 0.028 * sin(lane)) + float(i) / _cloud.instance_count, 1.0)
		var pulse := sin(age * PI)
		var turn := lane + _step * 0.571
		var diameter := _shape.y * (0.343 + age * 1.117) * (1.0 + 0.17 * sin(turn))
		var x := _shape.w * age * age + 0.153 * sin(turn * 1.328) * age
		var y := _shape.z * 0.361 + 0.132 + _shape.x * age * (0.713 + 0.287 * _density)
		var at := Vector3(x, y, 0.143 * cos(turn))
		if _kind == Kind.HAY:
			at.z += x * 0.69
		var basis := _facing * Basis(Vector3.BACK, 0.414 * sin(turn) + lane)
		var size := Vector3(diameter * 1.178, diameter, 1)
		_cloud.set_instance_transform(i, Transform3D(basis.scaled_local(size), at))
		var tint := _smoke.lightened(0.164 * age)
		tint.a = _density * pulse * (0.317 - 0.134 * age) * _clarity
		_cloud.set_instance_color(i, tint)


func _refresh_flecks() -> void:
	var dark := _kind == Kind.BEAM or (_kind == Kind.STREET and _goal < 0.15)
	for i in _flecks.instance_count:
		var lane := _phase + i * 1.463
		var age := fposmod(_step * (0.707 + 0.231 * sin(lane)) + i * 0.314, 1.0)
		var x := _shape.w * age * 0.69 + sin(lane * 7.08 + age * 4.24) * 0.205
		var at := Vector3(x, 0.068 + age * _shape.x * 0.682, 0.124 * cos(lane))
		if _kind == Kind.HAY:
			at.z += x * 0.74
		var basis := _facing * Basis(Vector3.BACK, _shape.w * -0.362 + 0.57 * sin(lane + age * TAU))
		var size := Vector3(0.043, 0.123 if i % 3 == 0 else 0.076, 1.0)
		_flecks.set_instance_transform(i, Transform3D(basis.scaled_local(size), at))
		var color := ASH if dark else GLOW.lerp(COAL, age)
		color.a = sin(age * PI) * _density * (0.72 + 0.25 * sin(lane)) * _clarity
		_flecks.set_instance_color(i, color)
