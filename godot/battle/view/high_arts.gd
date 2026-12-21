extends RefCounted
## 战阵、守御、猛兽与骑战的局部笔触。只读起手者、命中点和战斗时钟，所有随机感均取固定相位。
const Brush = preload("res://battle/view/battle_strokes.gd")


static func stream(c: CanvasItem, first: Vector2, last: Vector2, t: float, ink: Color) -> void:
	var normal := first.direction_to(last).orthogonal()
	for j in 2:
		var previous := first
		for i in 16:
			var f := maxf(0, t - (15 - i) * 0.037)
			var arc := sin(PI * f) * (24 + sin(f * TAU * 2 + j) * 14)
			var pt := first.lerp(last, f) + normal * arc * (1.0 if j == 0 else -0.8)
			if i > 0:
				c.draw_line(previous, pt, Brush.fade(ink, i / 15.0), 1.0 + i * 0.16)
			previous = pt
		Brush.spark(c, previous, t + j, 8.0, ink)


static func sigil(c: CanvasItem, center: Vector2, t: float, ink: Color) -> void:
	var r := 26.0 + 24.0 * smoothstep(0.0, 0.59, t)
	var turn := t * 1.56
	Brush.ring(c, center, r * 0.72, Brush.fade(ink, 0.64), 12)
	for i in 8:
		var angle := TAU * i / 8.0 + turn
		var dir := Vector2.from_angle(angle)
		var across := dir.orthogonal()
		var a := center + dir * r
		var b := center + Vector2.from_angle(angle + TAU * 3 / 8.0) * r
		c.draw_line(a, b, Brush.fade(ink, 0.35), 1.5)
		for line in 3:
			var point := a + dir * line * 4.2
			if (i & (1 << line)) == 0:
				c.draw_line(point - across * 7.2, point + across * 7.2, ink, 1.8)
			else:
				c.draw_line(point - across * 7.2, point - across * 1.9, ink, 1.8)
				c.draw_line(point + across * 1.9, point + across * 7.2, ink, 1.8)


static func command(c: CanvasItem, center: Vector2, t: float, ink: Color) -> void:
	var rise := smoothstep(0.0, 0.84, t)
	for i in 8:
		var angle := i * 0.7854 + t * 0.65
		var axis := Vector2(cos(angle), sin(angle) * 0.32)
		var heel := center + axis * 44.0 + Vector2(0, 43.0)
		var flare := heel - Vector2(0, (62 + sin(angle * 3.0) * 21) * rise)
		Brush.streak(c, heel, flare, 2.4, ink)
		Brush.leaf(c, flare, -PI * 0.5, 5.0, ink)
	var pin := center - Vector2.UP * (29.0 - rise * 37.0)
	Brush.ring(c, pin, 18.0, ink, 8)
	Brush.spark(c, pin, PI * 0.25, 22.0, Color(Brush.WHITE, ink.a))


static func wings(c: CanvasItem, mid: Vector2, t: float, ink: Color, inverted: bool) -> void:
	var flare := smoothstep(0.02, 0.68, t)
	var sign_y := 1.0 if inverted else -1.0
	for i in 7:
		var length := 19.0 + (6 - i) * 8.6
		for side in [-1.0, 1.0]:
			var root := mid + Vector2(side * (11 + i * 2), (i - 3) * 2.8)
			var tip := root + Vector2(side * length * flare, (34.0 - i * 9) * sign_y * flare)
			Brush.streak(c, root, tip, 4.6 - i * 0.3, Brush.fade(ink, 0.91 - i * 0.06))


static func echo(c: CanvasItem, center: Vector2, t: float, ink: Color) -> void:
	for i in 3:
		var age := clampf(t * 1.5 - i * 0.24, 0, 1)
		var radius := 12 + 58 * age
		var pulse := Brush.fade(ink, 1.0 - age)
		Brush.ring(c, center, radius, pulse, 24)
		for step in 4:
			Brush.crescent(c, center, radius - 3, step * PI * 0.5 + t * PI, 1.1, 4.6, pulse)


static func wall(c: CanvasItem, center: Vector2, t: float, ink: Color) -> void:
	var up := smoothstep(0.0, 0.48, t)
	for i in 5:
		var base := center + Vector2((i - 2) * 22, 42)
		var heading := base - Vector2(0, (74.0 - absi(i - 2) * 7.0) * up)
		Brush.streak(c, base, heading, 5.3, ink)
		if i > 0:
			c.draw_line(base, base - Vector2(22, 0), ink, 2.3)


static func claws(c: CanvasItem, center: Vector2, dir: float, t: float, ink: Color, heavy: bool) -> void:
	var n := 2 if heavy else 3
	var distance := smoothstep(0.0, 0.32, t)
	for i in n:
		var offset := (i - (n - 1) * 0.5) * (29 if heavy else 13)
		var start := center + Vector2(-dir * 42 + offset, -45)
		var end := center + Vector2(dir * 36 + offset, 42)
		Brush.streak(c, start, start.lerp(end, distance), 9 if heavy else 5, ink)
		if heavy:
			Brush.spark(c, end, t, 14 * distance, Color(Brush.WHITE, ink.a))


static func cavalry(c: CanvasItem, center: Vector2, t: float, dir: float, ink: Color, hero: bool) -> void:
	var pace := smoothstep(0, 0.58, t)
	for row in 3:
		var y := (row - 1) * 17.0
		var point := center + Vector2((pace * 44 - 21) * dir, y)
		Brush.streak(c, point - Vector2(68 * dir, 3), point + Vector2(56 * dir, 0), 7 - row, ink)
		Brush.crescent(c, point, 34 + 15 * pace, 0 if dir > 0 else PI, 2.16, 5.4, ink)
	if hero:
		for i in 4:
			var axis := Vector2.from_angle(i * PI / 2 + 0.16 * t)
			Brush.streak(c, center - axis * 15, center + axis * (45.0 + pace * 29.0), 9.8, ink)
		Brush.ring(c, center, 36 + 22 * pace, Color("ffe2a8", ink.a), 8)
