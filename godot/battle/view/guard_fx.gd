extends RefCounted
## 守御与号令沿用对应招式图的钟、山、阴阳、阵旗和战鼓图案。画面不参与驱散判定。
const Brush = preload("res://battle/view/battle_strokes.gd")
const GOLD := Color("ffe39c")
const SKY := Color("9ae6ff")


static func mirror(c: CanvasItem, id: String, p: Vector2, t: float, tint: Color) -> void:
	match id:
		"reflect_iron_bell":
			_bell(c, p, t, tint)
		"reflect_taishan":
			_mountain(c, p, t, tint)
		"reflect_qiankun":
			_harmony(c, p, t, tint)


static func _oval(c: CanvasItem, center: Vector2, width: float, ink: Color, height := 0.19) -> void:
	var edge := PackedVector2Array()
	for i in 25:
		var angle := i * TAU / 24.0
		edge.append(center + Vector2(cos(angle) * width, sin(angle) * width * height))
	c.draw_polyline(edge, Brush.fade(ink, 0.28), 5.5)
	c.draw_polyline(edge, ink, 1.9)


static func _bell(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	var settle := smoothstep(0, 0.36, t)
	var center := p + Vector2.UP * (17.0 - 14.0 * settle)
	var gold := Color(GOLD, ink.a)
	Brush.ring(c, center + Vector2.UP * 38, 6.1, gold, 10)
	var shoulder := center - Vector2.DOWN * 11
	c.draw_arc(shoulder, 25, PI, TAU, 20, gold, 3.1)
	for side: float in [-1, 1]:
		var edge := shoulder + Vector2(side * 25.0, 0)
		c.draw_polyline(PackedVector2Array([edge, center + Vector2(side * 28, 13),
			center + Vector2(side * 34, 24), center + Vector2(side * 39, 33)]), ink, 3.3)
		Brush.streak(c, edge, center + Vector2(side * 23.0, 22), 1.6, gold)
	_oval(c, center + Vector2.DOWN * 7.0, 28, gold)
	_oval(c, center + Vector2.DOWN * 33.0, 39, ink)
	_oval(c, center + Vector2.DOWN * 37.0, 41 + settle * 13.0, Brush.fade(ink, 0.68))


static func _mountain(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	var rise := smoothstep(0, 0.47, t)
	var jade := Color("76dcad", ink.a)
	for i in 3:
		var x := (i - 1) * 31.0
		var y := 34.0 - rise * (86.0 if i == 1 else 54.0)
		var ridge := p + Vector2(x, y)
		var base := p + Vector2(x, 36)
		var points := PackedVector2Array([base + Vector2(-24, 0), ridge + Vector2(-9, 16),
			ridge + Vector2(0, 1), ridge + Vector2(8, 5), base + Vector2(24, 0)])
		c.draw_polyline(points, Brush.fade(jade, 0.28), 8)
		c.draw_polyline(points, jade, 2.9)
		Brush.streak(c, ridge, base + Vector2(8, 0), 2.15, ink)
	Brush.streak(c, p + Vector2(-53, 33), p + Vector2(53, 33), 3.3, ink)
	Brush.spark(c, p + Vector2(0, 35.0 - 86.0 * rise), PI * 0.25, 13, ink)


static func _harmony(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	var radius := 29.0 + smoothstep(0, 0.47, t) * 15.0
	for i in 2:
		var angle := t * 4.7 + i * PI
		var center := p + Vector2.from_angle(angle) * radius * 0.5
		var tint := Color(GOLD if i == 0 else Color("c387fc"), ink.a)
		Brush.crescent(c, p, radius, angle + PI * 0.5, PI, 8.4, tint)
		Brush.crescent(c, center, radius * 0.5, angle - PI * 0.5, PI, 4.1, tint)
		c.draw_circle(center, 5, tint)
		c.draw_circle(center, 2.5, Color(Brush.WHITE, ink.a))
	_oval(c, p + Vector2.DOWN * 39, radius + 14.0, ink)


static func dome(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	var rise := smoothstep(0, 0.48, t)
	var base := p + Vector2.DOWN * 28
	var span := 46.0
	var frost := Color(SKY, ink.a)
	_oval(c, base, span + 5, frost)
	for i in [-2.0, -1.0, 0.0, 1.0, 2.0]:
		var points := PackedVector2Array()
		for j in 10:
			var angle := j * PI / 18.0
			var pos := Vector2(i * span * cos(angle) * 0.5, -72.0 * rise * sin(angle))
			points.append(base + pos)
		c.draw_polyline(points, Brush.fade(ink, 0.93 if absf(i) > 1.0 else 0.57), 2)
	for line in 3:
		var a := 0.374 + line * 0.382
		_oval(c, base - Vector2.DOWN * (72.0 * rise * sin(a)), span * cos(a), Brush.fade(frost, 0.77), 0.115)


static func banner(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	var wave := sin(t * 9.7)
	var tip := p + Vector2(-31, 28 - 69 * smoothstep(0, 0.27, t))
	Brush.streak(c, p + Vector2(-31, 39), tip, 2.9, ink)
	Brush.leaf(c, tip, PI * 0.5, 8, ink)
	for strand in 3:
		var edge := PackedVector2Array()
		for i in 14:
			var x := i * 5.0
			var wobble := sin(t * 9.7 - i * 0.41) * 4.1 * (i / 13.0)
			edge.append(tip + Vector2(x, 9 + strand * (6.8 + wave) + wobble))
		c.draw_polyline(edge, Color("e95535", ink.a * 0.88), 5)
		if strand != 1:
			c.draw_polyline(edge, ink, 1.5)


static func drum(c: CanvasItem, p: Vector2, t: float, ink: Color) -> void:
	var beat := sin(PI * smoothstep(0.05, 0.5, t))
	Brush.ring(c, p, 24.0 + beat * 3.0, ink, 20)
	for i in 12:
		c.draw_circle(p + Vector2.from_angle(i * PI / 6.0) * 21, 1.7, Color(GOLD, ink.a))
	for side: float in [-1, 1]:
		var hit := p + Vector2(side * (10.0 - beat * 3.4), 6 - beat * 10.0)
		Brush.streak(c, p + Vector2(side * 31.0, 38), hit, 3.6, Color(GOLD, ink.a))
		c.draw_circle(hit, 5.8, ink)
		Brush.crescent(c, p, 31 + 29 * beat, 0.0 if side > 0 else PI, 1.52, 2.6, ink)
