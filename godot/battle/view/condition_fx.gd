extends RefCounted
## 命中以外的短动作。每一笔都由已发生的结算事件触发，停留在本人肩线与脚点之间。
const Brush = preload("res://battle/view/battle_strokes.gd")
const ICE := Color("9de9ff")
const JADE := Color("8effd4")
const COPPER := Color("f59962")
const GOLD := Color("ffe799")


static func paint(c: CanvasItem, kind: String, p: Vector2, direction: float, t: float) -> void:
	var a := 1.0 - smoothstep(0.46, 1.0, t)
	var progress := smoothstep(0.0, 0.71, t)
	match kind:
		"charge":
			_draw_in(c, p, progress, Color("ffd07a", a), true)
		"breath":
			_draw_in(c, p, progress, Color(JADE, a), false)
		"cleanse":
			_clean(c, p, progress, Color(JADE, a))
		"evade":
			_evade(c, p, direction, progress, Color(ICE, a))
		"return_spear", "return_sword":
			_answer(c, p, -direction, progress, kind == "return_spear", a)
		"spear_ready", "shield_gain":
			_ready_guard(c, p, direction, progress, kind == "spear_ready", a)
		"armor_crack":
			_split(c, p, progress, Color(COPPER, a))
		"pushed", "collision", "interrupted":
			_rush(c, p, -direction, progress, kind, a)
		"toxin", "mist":
			_venom(c, p, progress, kind == "mist", a)
		"burn":
			_scorch(c, p, t, a)
		"arrows", "blades":
			_barrage(c, p, progress, kind == "blades", a)


static func _draw_in(c: CanvasItem, p: Vector2, t: float, ink: Color, charged: bool) -> void:
	var r := lerpf(57.0, 13.0, t)
	var count := 5 if charged else 2
	for i in count:
		var angle := TAU * i / count + t * 2.19
		var extent := 0.98 if charged else 2.46
		Brush.crescent(c, p, r, angle, extent, 3.35, ink)
		var head := p + Vector2.from_angle(angle + extent * 0.5) * r
		if charged:
			Brush.streak(c, head, head.lerp(p, 0.72), 2.8, ink)
		else:
			Brush.leaf(c, head, angle - 0.4, 6.0, ink)
	Brush.spark(c, p, t * PI * 0.5, 5 + 11 * t, ink)


static func _clean(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	for i in 7:
		var offset := Vector2((i - 3) * 11.0, 33 - (62 - absi(i - 3) * 7) * t)
		var tip := p + offset + Vector2(sin(i * 2.37 + t * PI) * 5, 0)
		Brush.streak(c, tip + Vector2.DOWN * 19, tip, 2.0, ink)
		Brush.spark(c, tip, PI * 0.25, 6, Color(GOLD, ink.a))


static func _evade(c: CanvasItem, p: Vector2, direction: float, t: float, ink: Color) -> void:
	# 只在肩旁掠过风痕，避开正中命中火星。
	for i in 4:
		var center := p + Vector2(-direction * (21 + 46 * t), -34 + i * 16.0)
		var reach := Vector2(direction * (19 + 4 * cos(i)), -6.0)
		Brush.streak(c, center + reach, center - reach, 1.9, ink)


static func _answer(c: CanvasItem, p: Vector2, dir: float, t: float, spear: bool, a: float) -> void:
	var start := p - Vector2(dir * 75.0, 1)
	if spear:
		var tip := p + Vector2((t * 104 - 42) * dir, 0)
		Brush.streak(c, start, tip, 6.0, Color(ICE, a))
		for side: float in [-1, 1]:
			Brush.streak(c, tip - Vector2(dir * 28, side * 8), tip, 2.6, Color(GOLD, a))
	else:
		var arc := 0.0 if dir > 0.0 else PI
		Brush.crescent(c, p, 36 + 12 * t, arc + (1.0 - t) * 1.4, 2.71, 7, Color(ICE, a))
		Brush.streak(c, p + Vector2(-dir * 49, 41), p + Vector2(dir * 44, -36), 3, Color(GOLD, a))


static func _ready_guard(c: CanvasItem, p: Vector2, dir: float, t: float, spear: bool, a: float) -> void:
	# 只沿出招者身前收势，和在受击者身上展开的反击、耗盾光分开。
	var angle := 0.0 if dir > 0.0 else PI
	var radius := 57.0 - 18.0 * t
	var touch := p + Vector2(dir * radius, -10)
	if spear:
		Brush.crescent(c, p, radius, angle + dir * (1.0 - t), 1.69, 3.3, Color(ICE, a))
		var tip := touch + Vector2(dir * 13, -26)
		Brush.streak(c, touch - Vector2(dir * 20, -44), tip, 3.4, Color(ICE, a))
		Brush.leaf(c, tip, Vector2(dir, -2).angle(), 9, Color(GOLD, a))
	else:
		Brush.crescent(c, p, radius, angle, 1.83, 3.9, Color(GOLD, a))
		Brush.spark(c, touch, 0.0, 6 + t * 9, Color(GOLD, a))


static func _split(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	# 两瓣裂甲移向肩侧，破法另有放射状金屑。
	for side: float in [-1.0, 1.0]:
		var at := p + Vector2(side * (12 + 25 * t), 22 * t * t - 1)
		var half := PackedVector2Array([at + Vector2(0, -21), at + Vector2(17 * side, -14),
			at + Vector2(13 * side, 11), at + Vector2(0, 21), at + Vector2(6 * side, 5),
			at + Vector2(-1 * side, -3), at + Vector2(5 * side, -12), at + Vector2(0, -21)])
		c.draw_polyline(half, Color("612d22", ink.a), 4.6)
		c.draw_polyline(half, ink, 2.5)


static func _rush(c: CanvasItem, p: Vector2, dir: float, t: float, kind: String, a: float) -> void:
	if kind == "interrupted":
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8.0 + 0.26)
			Brush.streak(c, p + ray * (16 + t * 37), p + ray * (35 + t * 39), 2.8, Color(ICE, a))
		return
	if kind == "collision":
		for i in 5:
			var chip := p + Vector2((i - 2) * 15.0 * t, 29 - sin(PI * t) * (18 + i % 3 * 11))
			Brush.leaf(c, chip, i * 1.13 + t * PI, 7 - 2 * t, Color(COPPER, a))
		return
	for i in 2:
		var tip := p + Vector2(dir * (23 + 38 * t - i * 17), 0)
		for side: float in [-1, 1]:
			Brush.streak(c, tip - Vector2(dir * 19, side * 21), tip, 4.7, Color(GOLD, a))


static func _venom(c: CanvasItem, p: Vector2, t: float, mist: bool, a: float) -> void:
	var shade := Color("c489ff") if mist else Color("bded67")
	for i in 6:
		var rising := fposmod(t * 0.7 + i * 0.38, 1.0)
		var tip := p + Vector2((i - 2.5) * 14.0 + 5.0 * sin(5.73 * rising + i), 39.0 - 76 * rising)
		var r := (11.0 if mist else 5.1) * (0.68 + 0.6 * rising)
		var power := a * sin(rising * PI)
		c.draw_circle(tip, r, Color(shade, power * 0.29))
		c.draw_arc(tip, r, -2.86, -0.27, 8, Color(shade, power), 1.6)


static func _scorch(c: CanvasItem, p: Vector2, t: float, a: float) -> void:
	for i in 6:
		var base := p + Vector2((i - 2.5) * 13.0, 35)
		var tip := base + Vector2(sin(9.8 * t + 4.511 * i) * 7.0, -15.0 - 31 * sin(2.873 * t + i * 1.374) ** 2)
		Brush.streak(c, base, tip, 6.3, Color("fa6d35", a))
		Brush.streak(c, base, base.lerp(tip, 0.72), 2.6, Color(GOLD, a))


static func _barrage(c: CanvasItem, p: Vector2, t: float, blades: bool, a: float) -> void:
	for i in 3:
		var at := p + Vector2(24 * (i - 1), -41 + t * (63 + i * 7))
		var ink := Color(ICE if blades else GOLD, a)
		if blades:
			Brush.crescent(c, at, 12, 4.18 * i + 7 * t, 3.72, 5.1, ink)
		else:
			var axis := Vector2(-0.41, 1.0)
			Brush.streak(c, at - axis * 29, at, 2.2, ink)
			Brush.leaf(c, at, axis.angle(), 6.2, ink)
