@tool
extends RefCounted
## 一段桥湾用一条闭合曲线。沿弧长前进，游速、换气和摆尾各有节拍。
## 鱼不会穿出本湾的包络，多尾同行时留出一尾身长，不在下一圈追叠。

const Space = preload("res://world/view3d/space3d.gd")
const NEAR_BANK := 0.76
const GAP := 1.24
const RED_TAIL := 3
const MID_WATER := (Space.WATER_LEVEL + Space.RIVERBED) * 0.5
const DEPTH := Space.WATER_LEVEL - Space.RIVERBED
const SHAPE := [
	Vector2(0.0, 0.48), Vector2(0.16, 0.09), Vector2(0.51, 0.16), Vector2(0.83, 0.07),
	Vector2(1.0, 0.52), Vector2(0.82, 0.91), Vector2(0.48, 0.82), Vector2(0.16, 0.95)
]

class Swimmer:
	var distance: float
	var length: float
	var speed: float
	var phase: float
	var colour: int
	var clock: float
	var pace: float
	var drift: float


var _path := Curve2D.new()
var _length := 0.0
var _school: Array[Swimmer] = []
var _start: int


func _init(bay: Rect2, focus: bool, east: bool, index: int) -> void:
	_start = index
	var source := RandomNumberGenerator.new()
	source.seed = hash([bay.position, bay.size, "pond"])
	var bounds := bay.grow(-NEAR_BANK)
	if bounds.size.x < 3.8 or bounds.size.y < 2.3 or DEPTH < 0.18:
		return
	_course(bounds, source, not east and not focus)
	if focus:
		_add(bounds, Vector2(0.43, 0.14), 0, source)
		_add(bounds, Vector2(1.0, 0.52), 1, source)
		_add(bounds, Vector2(0.47, 0.83), 2, source)
	elif east:
		# 养鱼杂役说的红尾鱼常在东畔水浅处浮头。
		_add(bounds, Vector2(0.74, 0.12), RED_TAIL, source)
		_add(bounds, Vector2(0.0, 0.48), 0, source)
	else:
		_add(bounds, Vector2(0.21, 0.95), source.randi_range(0, 1), source)
		_add(bounds, Vector2(0.82, 0.09), 2, source)
	_school.sort_custom(func(a: Swimmer, b: Swimmer) -> bool: return a.distance < b.distance)


func count() -> int:
	return _school.size()


func _course(bounds: Rect2, rng: RandomNumberGenerator, reverse: bool) -> void:
	var knots := PackedVector2Array()
	for p: Vector2 in SHAPE:
		var z := 1.0 - p.y if reverse else p.y
		z += rng.randf_range(-0.039, 0.039)
		knots.append(bounds.position + Vector2(p.x, z) * bounds.size)
	_path.bake_interval = 0.09
	# 各段的四个控制点均在预留岸距内，整条贝塞尔曲线随之留在水中。
	for i in range(knots.size() + 1):
		var at := knots[i % knots.size()]
		var tangent := (knots[(i + 1) % knots.size()] - knots[posmod(i - 1, knots.size())]) / 6.0
		var before := (at - tangent).clamp(bounds.position, bounds.end)
		var after := (at + tangent).clamp(bounds.position, bounds.end)
		_path.add_point(at, before - at, after - at)
	_length = _path.get_baked_length()


func _add(bounds: Rect2, start: Vector2, variety: int, rng: RandomNumberGenerator) -> void:
	var fish := Swimmer.new()
	fish.distance = _path.get_closest_offset(bounds.position + bounds.size * start)
	fish.colour = variety
	fish.length = minf(rng.randf_range(0.61, 0.86), (DEPTH * 0.5 - 0.015) / 0.11)
	fish.pace = rng.randf_range(0.42, 0.72)
	fish.speed = fish.pace
	fish.phase = rng.randf()
	fish.clock = rng.randf_range(0.0, 60.0)
	fish.drift = rng.randf_range(-0.055, 0.055)
	_school.append(fish)


func advance(delta: float, batch: MultiMesh) -> void:
	for i in _school.size():
		var fish := _school[i]
		var next := _school[(i + 1) % _school.size()]
		var gap := fposmod(next.distance - fish.distance, _length)
		_swim(fish, delta, gap)
		_pose(fish, _start + i, batch)


func _swim(fish: Swimmer, delta: float, gap: float) -> void:
	fish.clock += delta
	# 短促拨水后滑行，到同伴身后自然收势。
	var beat := 0.55 + 0.35 * sin(fish.clock * 1.19) + 0.1 * sin(fish.clock * 3.03)
	var burst := smoothstep(0.65, 0.98, beat)
	var desired := fish.pace * (0.24 + beat + burst * 0.85) * smoothstep(GAP, GAP * 2.1, gap)
	fish.speed = move_toward(fish.speed, desired, delta * (1.35 if burst > 0.3 else 0.57))
	var step := minf(fish.speed * delta, maxf(0.0, gap - GAP))
	fish.distance = fposmod(fish.distance + step, _length)
	# 一个相位周期内，尾鳍拍两次，胸鳍舒合一次。
	fish.phase = fposmod(fish.phase + (0.20 + fish.speed / fish.length * 0.70) * delta, 1.0)


func _pose(fish: Swimmer, slot: int, batch: MultiMesh) -> void:
	var point := _path.sample_baked(fish.distance)
	var behind := _path.sample_baked(fposmod(fish.distance - 0.32, _length))
	var ahead := _path.sample_baked(fposmod(fish.distance + 0.32, _length))
	var direction := behind.direction_to(ahead)
	var bend := clampf(behind.direction_to(point).cross(point.direction_to(ahead)) * 3.5, -1.0, 1.0)
	var forward := Vector3(direction.x, 0.0, direction.y)
	var across := forward.cross(Vector3.UP)
	var basis := Basis(forward, Vector3.UP, across).scaled(Vector3.ONE * fish.length)
	var height := MID_WATER + 0.006 * sin(fish.clock * 1.47)
	if fish.colour == RED_TAIL:
		height += 0.007 * smoothstep(0.34, 0.95, sin(fish.clock * 0.74))
	var at := Vector3(point.x, height, point.y) + across * (fish.drift + sin(fish.clock * 0.83) * 0.057)
	batch.set_instance_transform(slot, Transform3D(basis, at))
	var stroke := clampf(fish.speed / fish.length * 0.62, 0.05, 1.0)
	batch.set_instance_custom_data(slot, Color(fish.phase, stroke, 0.5 + 0.5 * bend, (fish.colour + 0.5) / 4.0))
