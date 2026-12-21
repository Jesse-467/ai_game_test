extends RefCounted

const TONES := {
	"white": Color("fff9e8"), "gold": Color("ffcf60"), "red": Color("ff583e"),
	"purple": Color("bc82ff"), "jade": Color("63f9bc"), "ice": Color("84eaff"),
	"ember": Color("ff852f"), "blue": Color("6ad8ff"), "crimson": Color("d72e29")
}
const NIGHT := Color("0e1823")


static func tone(key: String) -> Color:
	return TONES.get(key.to_lower(), TONES.white)


static func glow(c: Control, at: Vector2, radius: float, color: Color) -> void:
	for i in range(4, 0, -1):
		c.draw_circle(at, radius * i * 0.25, Color(color, color.a * (0.05 + (4 - i) * 0.03)))


static func star(c: Control, at: Vector2, radius: float, color: Color) -> void:
	var center := at.round()
	var points := PackedVector2Array()
	for i in range(8):
		var dir := Vector2.from_angle(PI * 0.25 * i)
		points.append(center + dir * radius * (1.0 if i % 2 == 0 else 0.23))
	if radius > 1:
		c.draw_colored_polygon(points, color)


static func streak(c: Control, start: Vector2, end: Vector2, width: float, color: Color) -> void:
	if width < 0.2 or start.distance_squared_to(end) < 4:
		return
	var wing := start.direction_to(end).orthogonal() * width
	var middle := start.lerp(end, 0.56)
	var points := PackedVector2Array([start, middle + wing, end, middle - wing])
	c.draw_colored_polygon(points, color)


static func speck(c: Control, at: Vector2, extent: float, color: Color) -> void:
	c.draw_rect(Rect2(at.round(), Vector2.ONE * maxf(1, roundf(extent))), color)
