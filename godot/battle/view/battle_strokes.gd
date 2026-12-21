extends RefCounted
## 战场笔触。几何轨迹共用同一组起止点，避免走到半程光芯与外晕分离。
const WHITE := Color("fff7db")


static func fade(color: Color, strength: float) -> Color:
	return Color(color, clampf(color.a * strength, 0.0, 1.0))


static func streak(c: CanvasItem, start: Vector2, end: Vector2, radius: float, color: Color) -> void:
	if radius < 0.2 or start.distance_squared_to(end) < 4.0:
		return
	var normal := start.direction_to(end).orthogonal() * radius
	var middle := start.lerp(end, 0.65)
	for i in 3:
		var edge: Vector2 = normal * [1.73, 0.8, 0.22][i]
		var shade: Color = [fade(color, 0.23), color, fade(WHITE, color.a)][i]
		c.draw_colored_polygon(PackedVector2Array([start, middle + edge, end, middle - edge]), shade)


static func spark(c: CanvasItem, origin: Vector2, angle: float, radius: float, color: Color) -> void:
	if radius < 1.0:
		return
	for i in 2:
		var axis := Vector2.from_angle(angle + i * PI / 2.0) * radius
		streak(c, origin - axis, origin + axis, radius * 0.17, color)


## 月牙用粗细渐变的连续弧段形成尖锋，留出中央的人物轮廓。
static func crescent(c: CanvasItem, center: Vector2, radius: float, angle: float, span: float,
		width: float, color: Color) -> void:
	if radius <= 0 or span < 0.08 or width < 0.1:
		return
	var start := angle - span * 0.5
	c.draw_arc(center, radius, start, start + span, 24, fade(color, 0.14), width * 1.8)
	for i in 16:
		var a := start + span * i / 16.0
		var b := a + span / 16.0
		var r := width * sin(PI * (i + 0.5) / 16.0)
		var p := center + Vector2.from_angle(a) * radius
		var q := center + Vector2.from_angle(b) * radius
		c.draw_line(p, q, color, maxf(1, r))
	c.draw_arc(center, radius + 1, start, start + span, 36, fade(WHITE, color.a * 0.86), 2)


static func ring(c: CanvasItem, center: Vector2, radius: float, ink: Color, sides: int = 32) -> void:
	if radius < 3:
		return
	c.draw_arc(center, radius, 0, TAU, sides + 1, fade(ink, 0.28), 8)
	c.draw_arc(center, radius, 0, TAU, sides + 1, ink, 2)
	c.draw_arc(center, radius - 2, 0, TAU, sides + 1, fade(WHITE, ink.a * 0.68), 1)


static func gear(c: CanvasItem, center: Vector2, radius: float, angle: float, color: Color) -> void:
	ring(c, center, radius, color, 16)
	for i in 8:
		var out := Vector2.from_angle(angle + i * PI / 4)
		c.draw_line(center + out * (radius - 5), center + out * (radius + 5), color, 4)
		c.draw_line(center + out * (radius - 11), center + out * (radius - 7), fade(WHITE, color.a), 2)


static func leaf(c: CanvasItem, middle: Vector2, angle: float, length: float, tint: Color) -> void:
	if length <= 1.0:
		return
	var along := Vector2.from_angle(angle) * length
	var across := along.orthogonal() * 0.42
	var shape := PackedVector2Array([middle - along, middle + across, middle + along, middle - across])
	c.draw_colored_polygon(shape, tint)
	c.draw_line(middle, middle + along, fade(WHITE, tint.a), 1.1)


static func sparks(c: CanvasItem, p: Vector2, age: float, color: Color, uplifting: bool) -> void:
	# 固定相位，不采样规则层的随机数。命中后先向外迸射，再受重力或气流影响。
	for i in 13:
		var angle := i * 2.39996 + p.x * 0.031
		var speed := 72 + fposmod(i * 54.7, 90.0)
		var tail := Vector2.from_angle(angle) * speed
		tail.y -= 22.0 if not uplifting else 96.0
		var offset := tail * age * (1.0 - age * 0.59)
		offset.y += (84.0 if not uplifting else 12.0) * age * age
		var tint := Color(WHITE, color.a) if i % 3 == 0 else color
		var size := Vector2.ONE * maxi(1, roundi((1.0 - age) * (2.5 + i % 3)))
		c.draw_rect(Rect2((p + offset).round(), size), tint)
