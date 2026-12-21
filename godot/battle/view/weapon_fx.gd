extends RefCounted
## 飞行与短兵的像素笔触。起手点和朝向均由真实施招者与所选主目标给出。
const Brush = preload("res://battle/view/battle_strokes.gd")
const WHITE := Brush.WHITE
const RUSSET := Color("e5593a")
const GOLD := Color("ffd67b")


static func sword(c: CanvasItem, p: Vector2, axis: Vector2, t: float, color: Color, broad: bool) -> void:
	var reverse := axis.angle()
	if broad:
		Brush.crescent(c, p, 23, reverse + 0.38 - t * 0.74, 2.91, 9.1, color)
		Brush.crescent(c, p, 15, reverse - 0.61, 2.36, 3.2, GOLD)
	else:
		var edge := Vector2.from_angle(reverse - 0.83 + 1.33 * t)
		var root := p - edge * 34
		Brush.streak(c, root, p + edge * 15.0, 5.6, color)
		Brush.streak(c, root + edge.orthogonal() * 8, root - edge.orthogonal() * 8, 2.9, GOLD)
		Brush.crescent(c, p, 24.0, reverse - 0.63, 1.82, 2.2, color)


static func pole(c: CanvasItem, p: Vector2, axis: Vector2, t: float, ink: Color, halberd: bool) -> void:
	var normal := axis.orthogonal()
	var shoulder := p - axis * 17.0
	Brush.streak(c, shoulder - axis * 77, shoulder, 3.4, ink)
	Brush.leaf(c, p - axis * 6, axis.angle(), 14.0, Color(WHITE, ink.a))
	var ribbon := Color(RUSSET, ink.a)
	if halberd:
		Brush.crescent(c, shoulder - axis * 6, 18.0, axis.angle(), 2.69, 6.2, ink)
		ribbon = Color(GOLD, ink.a)
	else:
		c.draw_line(p - axis * 14.0, p + axis * 8.0, ink, 2)
	for i in 3:
		var flick := sin(PI * (2.0 * t + 0.33 * i)) * 5.8 + 3.0 * (i - 1)
		var tail := shoulder - axis * (23.0 + 3.1 * i) + normal * flick
		Brush.streak(c, shoulder, tail, 2.4, ribbon)


static func pair(c: CanvasItem, p: Vector2, axis: Vector2, t: float, ink: Color, spin: bool) -> void:
	var opening := 0.66 * (1.0 - t)
	for side: float in [-1, 1]:
		var shaft := axis.rotated(PI * t * 1.15 if spin else -opening * side)
		if spin and side < 0:
			shaft = -shaft
		var origin := p + (Vector2.ZERO if spin else axis.orthogonal() * side * 13.0)
		var blade := origin + shaft * (27.0 if spin else 12.0)
		Brush.streak(c, origin - shaft * 36, blade + shaft * 15, 3.4, ink)
		Brush.crescent(c, blade, 13.0, shaft.angle() + side * 0.61, 2.8, 5.2, ink)
		Brush.leaf(c, blade + shaft * 13, shaft.angle(), 9.6, Color(WHITE, ink.a))


static func volley(c: CanvasItem, p: Vector2, axis: Vector2, t: float, ink: Color, id: String) -> void:
	var twin := id == "twin_volley"
	var mechanism := id == "mechanism_bolt" or id == "puppet_cannon"
	var count := 2 if twin else (3 if mechanism else 1)
	var normal := axis.orthogonal()
	for i in count:
		var offset := (i - (count - 1) * 0.5) * (17 if twin else 11)
		var stagger := 0.0 if i == 1 and mechanism else sin(PI * t) * (7.0 + i * 12.0)
		var tip := p + normal * offset - axis * stagger
		var length := 31.0 if mechanism else 54.0
		var back := tip - axis * length
		Brush.streak(c, back - axis * 37, tip, 4.2 if mechanism else 3.2, Brush.fade(ink, 0.55))
		c.draw_line(back, tip, Color(WHITE, ink.a), 1.8)
		Brush.leaf(c, tip - axis * 4, axis.angle(), 8 if mechanism else 11, ink)
		if mechanism:
			c.draw_line(back - normal * 3.0, back + normal * 3.0, Color(GOLD, ink.a), 3.1)
		else:
			for side: float in [-1, 1]:
				Brush.streak(c, back - axis * 8 + normal * side * 4.8, back + axis * 11, 2.5, ink)
	if id == "sun_pierce_arrow":
		Brush.ring(c, p, 11.0 + 8.0 * sin(t * PI), ink, 12)
		Brush.spark(c, p, axis.angle(), 17, ink)


static func dart(c: CanvasItem, p: Vector2, axis: Vector2, t: float, ink: Color) -> void:
	var normal := axis.orthogonal()
	var flutter := sin(t * TAU * 1.9)
	for i: int in [-1, 0, 1]:
		var at := p + normal * (i * 19.0 * sin(t * PI)) - axis * absi(i) * 12
		var tip := at + axis * 8
		Brush.streak(c, at - axis * 39, tip, 2.6, ink)
		if i == 0:
			for side: float in [-1, 1]:
				var wing := at - axis * 9 + normal * side * (6 + flutter * 2.0)
				Brush.leaf(c, wing, axis.angle() + side * 0.57, 10.7, Color("cd70f2"))
			c.draw_circle(at, 2.7, WHITE)


static func needle(c: CanvasItem, p: Vector2, axis: Vector2, t: float, ink: Color, dispel: bool) -> void:
	var count := 3 if dispel else 1
	for i in count:
		var side := i - (count - 1) * 0.5
		var at := p + axis.orthogonal() * side * 8
		var stem := Vector2.from_angle(axis.angle() + side * 0.16 * (1.0 - t))
		c.draw_line(at, at - stem * 38, WHITE, 1.4)
		c.draw_line(at - stem * 21, at - stem * 36, ink, 3.7)
		c.draw_circle(at - stem * 37, 2.9, ink)
	Brush.spark(c, p, t * PI + 0.58, 9, ink)


static func palm(c: CanvasItem, p: Vector2, dir: float, t: float, ink: Color) -> void:
	var progress := smoothstep(0, 0.39, t)
	var center := p + Vector2(dir * (progress * 17.0 - 9.0), 6.0)
	c.draw_circle(center, 13.0, Brush.fade(ink, 0.42))
	Brush.ring(c, center, 14.0, ink)
	for i in 4:
		var foot := center + Vector2(dir * (i * 7.5 - 11.0), -5)
		var tip := foot + Vector2(dir * (i - 1) * 2.0, -27.0 + absi(i - 1) * 4.0)
		c.draw_line(foot, tip, ink, 4.2)
		c.draw_circle(tip, 2.1, ink)
	c.draw_line(center, center + Vector2(dir * 21, -7), ink, 5.7)


static func jaws(c: CanvasItem, p: Vector2, dir: float, t: float, ink: Color) -> void:
	var snap := 1.0 - smoothstep(0, 0.32, t)
	for side: float in [-1, 1]:
		var cheek := p + Vector2(-dir * 8, side * (3.0 + snap * 19.0))
		Brush.crescent(c, cheek, 28, side * PI * 0.5, 2.09, 5.4, ink)
		for tooth in 4:
			var x := dir * (tooth - 1.5) * 11.0
			var root := cheek + Vector2(x, side * (24.0 - absf(x) * 0.22))
			var length := 15.0 if tooth in [0, 3] else 9.0
			Brush.streak(c, root, root + Vector2(dir * 4, -side * length), 3.4, ink)
