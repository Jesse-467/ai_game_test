extends RefCounted

const Paint = preload("res://direction/visuals/pigment.gd")
const PAIRS := {
	"gold": ["ffd779", "fffced"], "white": ["abeaff", "ffffff"],
	"snow": ["b7dcff", "ffffff"], "wood": ["ae5c27", "ebbc6a"],
	"stone": ["354a57", "bcbdac"], "dust": ["a87847", "efc98f"],
	"fire": ["ff6128", "ffde64"], "leaves": ["699047", "d6b653"],
	"petals": ["ff9a99", "ffe3d9"], "purple": ["845bd7", "f5d9ff"]
}


static func render(c: Control, spot: Vector2, kind: String, p: float, zoom: float) -> void:
	var pair: Array = PAIRS.get(kind, PAIRS.gold)
	var alpha := clampf((1 - p) * 2.6, 0.0, 1.0)
	var primary := Color(Color(pair[0]), alpha)
	var accent := Color(Color(pair[1]), alpha)
	var force := 125 if kind in ["wood", "stone", "fire"] else 89
	if kind in ["gold", "white", "purple"]:
		Paint.glow(c, spot, 71 * zoom * (1.0 - p), primary)
		Paint.star(c, spot, 39 * zoom * (1 - p), accent)
	if kind in ["snow", "dust", "stone", "fire"]:
		c.draw_set_transform(spot.round(), 0.0, Vector2(1, 0.43))
		c.draw_arc(Vector2.ZERO, zoom * (21 + 80 * p), 0, TAU, 56, Color(accent, 0.85 * alpha), 3.3 * (1.0 - p) + 0.5)
		c.draw_set_transform(Vector2.ZERO)
	for i in range(30):
		var dir := Vector2.from_angle(float(i) * 2.4 + 0.5)
		var speed := 0.40 + 0.60 * absf(sin(i * 378.563))
		var delta := dir * force * p * speed
		var tint := primary if i % 3 else accent
		match kind:
			"wood", "stone":
				delta.y += -108.0 * p + 142 * p * p
				var start := spot + delta * zoom
				var end := start + dir.rotated(p * 7) * zoom * (16 if kind == "wood" else 8)
				c.draw_line(start.round(), end.round(), tint, 3 + i % 4)
			"leaves", "petals":
				delta += Vector2(sin(p * 12 + i) * 22, -130 + p * 160)
				Paint.speck(c, spot + delta * zoom, (i % 3) + 4, tint)
			"fire":
				delta.y -= p * 92
				var fire := spot + delta * zoom
				Paint.speck(c, fire, 4 + (i % 6), tint)
				Paint.speck(c, fire - Vector2(0, 5), 3, accent)
			"dust", "snow":
				delta.y += -45 * p + 39 * p * p
				delta.y *= 0.5
				Paint.speck(c, spot + delta * zoom, 3 + i % 5, tint)
			_:
				delta.y += 66 * p * p
				var point := spot + delta * zoom
				Paint.streak(c, point - dir * (14 - 12 * p) * zoom, point, 1.95 * zoom, tint)
