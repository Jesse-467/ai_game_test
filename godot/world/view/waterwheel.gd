@tool
extends RefCounted
## 木轮所在的竖直平面由水流和高度两轴张成。两个轮圈、木斗、辐条共用同一转角。
## foot 为水面中心，尺寸约 175 × 188。角度为零时木斗在最下方，向左下顺流运动。

const AXLE := Vector2(1.0, 25.0 / 56.0)
const FLOW := Vector2(-1.0, 25.0 / 56.0)
const UP := Vector2(0.0, -1.265)
const HUB := UP * 50.5
const WIDTH := 17.0
const PADDLES := 12
const ARC := TAU / PADDLES
const RATE := 0.59
const BARK := Color("36201d")
const TIMBER := Color("865034")
const OAK := Color("b87540")
const HONEY := Color("e5a85e")
const LIP := Color("ffcf83")
const IRON := Color("493d37")
const METAL := Color("caa478")
const FOAM := Color("d2fff3ce")


class Brush:
	var canvas: CanvasItem
	var tint: Color

	func _init(target: CanvasItem, color: Color) -> void:
		canvas = target
		tint = color

	func line(a: Vector2, b: Vector2, color: Color, width := 1.0) -> void:
		canvas.draw_line(a, b, tint * color, width)

	func face(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
		# 木斗转到侧边时个别面正好与视线平行。
		if absf((b - a).cross(d - a)) > 0.10:
			canvas.draw_colored_polygon(PackedVector2Array([a, b, c, d]), tint * color)

	func spot(at: Vector2, size: float, color: Color) -> void:
		var corner := (at - Vector2.ONE * size * 0.5).round()
		canvas.draw_rect(Rect2(corner, Vector2.ONE * size), tint * color)


static func paint(canvas: CanvasItem, foot: Vector2, time: float, rotating: bool,
		tint: Color = Color.WHITE) -> void:
	if tint.a <= 0.0:
		return
	var p := Brush.new(canvas, tint)
	var angle := 0.13 + (fposmod(time * RATE, TAU) if rotating else 0.0)
	canvas.draw_set_transform(foot)
	_ground(p, time, rotating)
	_trestle(p, -25.0, true)
	_wheel(p, -WIDTH, angle, true)
	_beam(p, HUB - AXLE * 29, HUB + AXLE * 30, 13, 0.20)
	_buckets(p, angle, rotating)
	_wheel(p, WIDTH, angle, false)
	_trestle(p, 25.0, false)
	_bearing(p, HUB + AXLE * 31, angle)
	if rotating:
		_spray(p, time, angle)
	else:
		_wedge(p)
	canvas.draw_set_transform(Vector2.ZERO)


static func _radial(theta: float, radius: float, tangent := 0.0) -> Vector2:
	return FLOW * (sin(theta) * radius + cos(theta) * tangent) \
			+ UP * (-cos(theta) * radius + sin(theta) * tangent)


static func _ground(p: Brush, time: float, running: bool) -> void:
	var u := AXLE * 30
	var v := FLOW * 53
	p.face(-u - v, u - v, u + v, -u + v, Color("112e395b"))
	for i in range(12):
		var lane := sin(i * 35.7) * 15
		var travel := fposmod(time * (19.0 + i % 5) + 37.5 * i, 94.0) - 46
		var a := AXLE * lane + FLOW * travel
		var length := 5 + i % 4 * 2
		p.line(a, a + FLOW * length, Color("79c8bd9e") if i % 3 else Color("35645e99"), 2)
		if running and i % 2 == 0:
			p.line(a + Vector2(1, -1), a + FLOW * (length * 0.6), FOAM)
	for sign_v in [-1.0, 1.0]:
		var base: Vector2 = FLOW * sign_v * 48.0
		_beam(p, base - AXLE * 27, base + AXLE * 27, 7, 0.36)


static func _pedestal(p: Brush, at: Vector2, shadow: float) -> void:
	var u := AXLE * 7.0
	var v := FLOW * 7.0
	var h := Vector2(0, 7)
	p.face(at + v - u, at + u + v, at + u + v + h, at - u + v + h, Color("514636"))
	p.face(at + u - v, at + u + v, at + u + v + h, at + u - v + h, Color("78624a"))
	p.face(at - u - v, at + u - v, at + u + v, at - u + v, Color("a9956a").darkened(shadow))
	p.line(at + v - u, at + u + v, Color("dad2a6"))
	p.line(at + u - v, at + u + v, Color("c3b78e"))
	p.spot(at + v + Vector2(1, 5), 3, Color("68804b"))
	p.spot(at + u + Vector2(-2, 3), 2, Color("403833"))


static func _beam(p: Brush, a: Vector2, b: Vector2, width: float, shade: float) -> void:
	var edge := a.direction_to(b).orthogonal()
	if edge.y > 0.0:
		edge *= -1
	var offset := edge * width * 0.27
	p.line(a, b, BARK, width + 2.5)
	p.line(a, b, TIMBER.darkened(shade), width)
	p.line(a + offset * 0.6, b + offset * 0.6, OAK.darkened(shade), width * 0.55)
	p.line(a + offset, b + offset, HONEY.darkened(shade), 1.5)
	p.line(a.lerp(b, 0.23) - offset, a.lerp(b, 0.68) - offset, BARK.darkened(shade), 1)


static func _trestle(p: Brush, x: float, rear: bool) -> void:
	var base := AXLE * x
	var block := base + HUB
	var dim := 0.28 if rear else 0.05
	for sign_v in [-1.0, 1.0]:
		var shoe: Vector2 = base + FLOW * sign_v * 48 + UP * 4
		_pedestal(p, shoe, dim)
		_beam(p, shoe, block + UP * 4, 9.0, dim)
		var toe := shoe.lerp(block, 0.12)
		var band := shoe.direction_to(block).orthogonal() * 5.1
		p.line(toe - band, toe + band, IRON, 4.0)
		p.line(toe - band, toe + band, METAL.darkened(dim))
	var cross := base + UP * 15
	_beam(p, cross - FLOW * 40, cross + FLOW * 40, 6, dim)
	for sign_v in [-1.0, 1.0]:
		_rivet(p, cross + FLOW * sign_v * 36)
	_beam(p, block - FLOW * 13, block + FLOW * 13, 12, dim)
	var cap := block + UP * 5
	p.face(cap - AXLE * 4 - FLOW * 13, cap + AXLE * 4 - FLOW * 13,
		cap + AXLE * 4 + FLOW * 13, cap - AXLE * 4 + FLOW * 13, HONEY.darkened(dim))
	_rivet(p, block + FLOW * 10)
	_rivet(p, block - FLOW * 10)


static func _wheel(p: Brush, x: float, angle: float, rear: bool) -> void:
	var center := HUB + AXLE * x
	var dim := 0.30 if rear else 0.0
	for i in range(PADDLES):
		var t := angle + ARC * i
		_beam(p, center + _radial(t, 6), center + _radial(t, 49), 4.4, dim)
	for i in range(PADDLES * 3):
		var t := angle + i * ARC / 3.0
		var end := t + ARC / 3.0
		var outer := center + _radial(t, 55)
		var tip := center + _radial(end, 55)
		var inner := center + _radial(t, 46)
		var heel := center + _radial(end, 46)
		var timber := OAK if i % 6 < 3 else Color("9f5f33")
		var bevel := AXLE * 4.0
		# 外沿及内壁按朝向揭出不同的侧面。
		if sin(t) - cos(t) * 0.706 > 0:
			p.face(outer, tip, tip - bevel, outer - bevel, HONEY.darkened(dim))
		else:
			p.face(inner, heel, heel - bevel, inner - bevel, BARK)
		p.face(outer, tip, heel, inner, timber.darkened(dim))
		p.line(outer, tip, BARK, 2.0)
		p.line(inner, heel, BARK, 2.0)
		p.line(center + _radial(t, 53), center + _radial(end, 53), HONEY.darkened(dim), 1.5)
		p.line(center + _radial(t, 48), center + _radial(end, 48), TIMBER.darkened(dim), 1.1)
		if i % 3 == 0:
			p.line(outer, inner, IRON, 3.8)
			_rivet(p, outer.lerp(inner, 0.5))
	_bearing(p, center, angle)


static func _buckets(p: Brush, angle: float, running: bool) -> void:
	# 从远到近画木斗，桶口、底板和两片侧板绕同一根轴转动。
	var angles: Array[float] = []
	for i in range(PADDLES):
		angles.append(angle + i * ARC)
	angles.sort_custom(func(a, b): return sin(a) - 0.706 * cos(a) < sin(b) - 0.706 * cos(b))
	var span := AXLE * (WIDTH - 0.8)
	for t in angles:
		var back := HUB + _radial(t, 49, -6)
		var lower := HUB + _radial(t, 60, -4)
		var edge := HUB + _radial(t, 60, 6)
		var front := HUB + _radial(t, 50, 7)
		var exposure := 0.16 + 0.16 * cos(t)
		p.face(back - span, lower - span, edge - span, front - span, BARK)
		p.face(back - span, back + span, lower + span, lower - span, TIMBER)
		p.face(back - span, back + span, front + span, front - span, Color("512e20"))
		if running and sin(t) > 0.1:
			var surface := back.lerp(lower, 0.55)
			p.line(surface - span, surface + span, Color("7fbec2"), 3.0)
		p.face(lower - span, lower + span, edge + span, edge - span, OAK.darkened(exposure))
		p.face(back + span, lower + span, edge + span, front + span, HONEY.darkened(exposure))
		p.line(lower - span, lower + span, BARK, 2)
		p.line(edge - span, edge + span, LIP.darkened(exposure), 2)
		p.line(edge - span, lower - span, BARK, 2)
		p.line(edge + span, lower + span, BARK, 2)
		var knot := edge.lerp(lower, 0.45)
		p.line(knot - span * 0.52, knot + span * 0.65, TIMBER)


static func _bearing(p: Brush, center: Vector2, angle: float) -> void:
	for layer in [[11, BARK], [9, OAK], [7, IRON], [4, METAL]]:
		var ring := PackedVector2Array()
		for i in range(12):
			ring.append(center + _radial(angle + i * ARC, layer[0]))
		p.canvas.draw_colored_polygon(ring, layer[1] * p.tint)
	_rivet(p, center)


static func _rivet(p: Brush, spot: Vector2) -> void:
	p.spot(spot, 4.0, BARK)
	p.spot(spot - Vector2(0.5, 0.5), 2.0, LIP)


static func _wedge(p: Brush) -> void:
	var at := HUB + AXLE * 23 + _radial(0.78, 47)
	var end := at + AXLE * 11
	p.line(at, end, BARK, 7)
	p.line(at, end, Color("636772"), 4)
	p.line(at + Vector2(0, -2), end + Vector2(0, -2), Color("cad6ce"))
	p.line(end, end + Vector2(-3, 11), Color("a03624"), 3)
	p.spot(end, 3, Color("ffc96c"))


static func _spray(p: Brush, time: float, angle: float) -> void:
	for i in range(9):
		var f := fposmod(time * 1.7 + i * 0.715, 1.0)
		var root := FLOW * 29 + AXLE * (sin(i * 23.4) * 14)
		var drop := root + FLOW * (f * 18) + UP * sin(f * PI) * (10 + 6 * sin(i * 4.1))
		p.spot(drop, 2.0 if i % 3 else 3.0, Color(FOAM, 1.0 - f * f))
	for i in range(PADDLES):
		var t := fposmod(angle + ARC * i, TAU)
		if t < 0.72 or t > 1.93:
			continue
		for side in [-1.0, 1.0]:
			var f := fposmod(time * 2.3 + i * 0.65 + side * 0.27, 1.0)
			var old := t - f * RATE / 2.3
			var height := 50.5 - cos(old) * 60
			if height <= 0:
				continue
			var at: Vector2 = AXLE * side * 11 + FLOW * (60 * sin(old) + 7 * f) + UP * height * (1.0 - f * f)
			p.line(at, at + Vector2(0, 2 + f * 3), Color(FOAM, 1.0 - f * f), 1.7)
