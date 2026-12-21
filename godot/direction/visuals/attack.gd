extends RefCounted
## 画面特效只读取戏中投影落点，不调用战斗结算。投射物以插值前后两点确定每帧朝向。

const Paint = preload("res://direction/visuals/pigment.gd")


static func render(c: Control, item: Dictionary, start: Vector2, target: Vector2, t: float, zoom: float, art) -> void:
	var color := Paint.tone(item.get("color", "white"))
	color.a = clampf((1 - t) * 4.0, 0, 1)
	var tip := target - Vector2(0, 32) * zoom
	var hand := start - Vector2(0, 33) * zoom
	match item.get("effect", ""):
		"arrow_volley":
			for i in range(-1, 2):
				_shaft(c, hand, tip, t, i, zoom, color, item.get("deflect", false))
		"spear_thrust":
			_thrust(c, hand, tip, t, zoom, color, item.get("flowers", false))
		"fire_pot":
			_pots(c, hand, target, t, zoom, art)
		"thunder_pillar":
			_bolt(c, target, t, zoom, item.get("gold", false))
		"claw":
			for i in range(-1, 2):
				var shift := Vector2(i * 11, i * 3) * zoom
				var start_at := tip + Vector2(-24, 24) * zoom + shift
				var end_at := tip + Vector2(21, -24) * zoom + shift
				var end_point := start_at.lerp(end_at, smoothstep(0.05, 0.58, t))
				Paint.streak(c, start_at, end_point, 6 * zoom, Color(color, color.a * 0.56))
				Paint.streak(c, start_at, end_point, 2 * zoom, Color(Color.WHITE, color.a))
		"halberd":
			_thrust(c, hand, tip, t, zoom, color, false)
			_crescent(c, hand, tip, t, zoom * 1.28, color)
			_crescent(c, hand + Vector2.UP * 12 * zoom, tip, t, zoom * 1.02, Color(Color("ffca59"), color.a))
		"slash_arc", "sword", "slash":
			_crescent(c, hand, tip, t, zoom, color)
		_:
			glint(c, hand, t, zoom, color)


static func glint(c: Control, at: Vector2, t: float, zoom: float, color: Color, side := 1.0) -> void:
	var axis := Vector2(43 * side, -47) * zoom
	var tail := at + Vector2(12 * side, 10) * zoom
	var tip := tail + axis * smoothstep(0, 0.55, t)
	var glow := Color(color, (1 - t) * 0.7)
	Paint.streak(c, tail, tip, 6 * zoom, glow)
	Paint.streak(c, tail, tip, 2.3 * zoom, color)
	Paint.glow(c, tip, 32 * zoom * sin(t * PI), color)
	Paint.star(c, tip, 18 * zoom * sin(t * PI), Color.WHITE)


static func _flight(start: Vector2, target: Vector2, t: float, i: int, zoom: float, reflect: bool) -> Vector2:
	var aim := target + Vector2(5 * i, 17 * i) * zoom
	var approach := clampf(t / 0.60, 0, 1)
	var at := start.lerp(aim, approach)
	at.y -= (15.0 + 3 * i) * zoom * 4 * approach * (1 - approach)
	if t > 0.60:
		var release := (t - 0.60) / 0.40
		if reflect:
			var facing := 1.0 if start.x > target.x else -1.0
			at += Vector2(facing * (83 + i * 26) * release, (-124.0 + i * 44) * release + 45 * release * release) * zoom
		else:
			at += start.direction_to(aim) * 48 * release * zoom
	return at


static func _shaft(c: Control, start: Vector2, target: Vector2, t: float, i: int, zoom: float,
		color: Color, reflect: bool) -> void:
	var p := _flight(start, target, t, i, zoom, reflect)
	var prior := _flight(start, target, maxf(t - 0.018, 0), i, zoom, reflect)
	var dir := prior.direction_to(p)
	if dir.is_zero_approx():
		return
	var tail := p - dir * 32 * zoom
	var wing := dir.orthogonal() * 3.1 * zoom
	Paint.streak(c, tail - dir * 40 * zoom, p, 2.5 * zoom, Color(color, color.a * 0.55))
	c.draw_line(tail, p, Color(Paint.NIGHT, color.a), 3 * zoom)
	c.draw_line(tail + wing * 0.4, p, color, zoom)
	c.draw_colored_polygon(PackedVector2Array([p + dir * 5 * zoom, p - dir * 5 * zoom + wing, p - dir * 5 * zoom - wing]), color)
	c.draw_line(tail - wing, tail + dir * 6 * zoom, Color(Paint.NIGHT, color.a), 2.5 * zoom)
	c.draw_line(tail + wing, tail + dir * 6 * zoom, Color(Paint.NIGHT, color.a), 2.5 * zoom)


static func _crescent(c: Control, start: Vector2, target: Vector2, t: float, zoom: float, color: Color) -> void:
	var dir := start.direction_to(target)
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	var progress := smoothstep(0, 0.7, t)
	var width := (48 + t * 29) * zoom
	var base := start.lerp(target, progress) - dir * width * 0.55
	var turn := dir.angle()
	var length := 2.3 * minf(1, t * 5.2)
	for layer in range(3):
		var prior := Vector2.ZERO
		for i in range(26):
			var u := i / 25.0
			var angle := turn - 1.2 + u * length
			var radius := width * (1.0 - 0.11 * layer)
			var at := (base + Vector2.from_angle(angle) * radius).round()
			if i:
				var thick := sin(PI * u) * zoom
				c.draw_line(prior, at, Color(color, color.a * 0.3), 1 + thick * 12)
				c.draw_line(prior, at, color, 1 + thick * (6 - 2 * layer))
				if layer == 0:
					c.draw_line(prior, at, Color(Color.WHITE, color.a), 1 + thick * 2.2)
			prior = at


static func _thrust(c: Control, start: Vector2, end: Vector2, t: float, zoom: float,
		color: Color, flowers: bool) -> void:
	var axis := start.direction_to(end)
	var arm := start + axis * (zoom * 12)
	var travel := smoothstep(0, 0.36, t)
	var reach := minf(start.distance_to(end) + 20, 168 * zoom)
	var tip := arm + axis * reach * travel
	for i in range(-1, 2):
		var side := axis.orthogonal() * 8 * i * zoom
		Paint.streak(c, arm + side, tip + side * 0.16, zoom * 3.2, color)
	Paint.streak(c, arm, tip, zoom * 1.7, Color(Color.WHITE, color.a))
	Paint.star(c, tip, 24 * sin(t * PI) * zoom, color)
	if flowers:
		for i in range(3):
			var center := tip + Vector2.from_angle(i * TAU / 3.0 + t) * (17 * zoom)
			var radius := (7.0 + 15 * t) * zoom
			c.draw_arc(center, radius, t * TAU, t * TAU + 4.4, 24, color, 2.6 * zoom)
			Paint.star(c, center, radius * 0.88, Color(Color.WHITE, color.a))


static func _pots(c: Control, start: Vector2, target: Vector2, t: float, zoom: float, art) -> void:
	var texture: Texture2D = art.sheets.tile("traces", 12)
	for i in range(2):
		var aim := target + Vector2(-37 if i == 0 else 39, 17 if i == 0 else -12) * zoom
		var p := clampf((t - i * 0.09) / 0.73, 0, 1)
		var spot := start.lerp(aim, p) - Vector2.UP * (-4 * p * (1.0 - p) * (125 + 32 * i) * zoom)
		var flame := Color("ff802e")
		var glow := Color("ffdf75")
		Paint.glow(c, spot, 42 * zoom, flame)
		if p < 1.0:
			c.draw_set_transform(spot.round(), p * 5.4)
			c.draw_texture_rect(texture, Rect2(Vector2.ONE * -17 * zoom, Vector2.ONE * 34 * zoom), false)
			c.draw_set_transform(Vector2.ZERO)
		for j in range(16):
			var smoke := sin(4.2 * j + t * 42)
			var back := Vector2(smoke * 9 + j * (1 if start.x > aim.x else -1), -j * 2 - 2)
			Paint.speck(c, spot + back * zoom, 2 + j % 4, glow if j % 3 == 0 else flame)


static func _bolt(c: Control, target: Vector2, t: float, zoom: float, gold: bool) -> void:
	var alpha := clampf((1 - t) * 2.7, 0, 1)
	var violet := Color("a66bff")
	var pulse := Color(Color("ffd45f") if gold else violet, alpha)
	var length := (target.y + 25) * minf(1, t * 4.5)
	var root := target - Vector2(0, length)
	for i in range(3):
		var path := PackedVector2Array()
		for k in range(14):
			var fraction := k / 13.0
			var sway := (i - 1) * 75.0 * (1.0 - fraction)
			var jitter := sin(floorf(t * 21) + 63.71 * k + 4.8 * i) * 26 * (1 - fraction)
			path.append((root.lerp(target, fraction) + Vector2((sway + jitter) * zoom, 0)).round())
		c.draw_polyline(path, Color(violet, 0.27 * alpha), 21 * zoom)
		c.draw_polyline(path, pulse, 8 * zoom)
		c.draw_polyline(path, Color(Color.WHITE, alpha), 2.8 * zoom)
	Paint.glow(c, target, 94 * zoom, pulse)
	Paint.star(c, target, 50 * zoom * sin(t * PI), pulse)
