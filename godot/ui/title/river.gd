extends Node2D
## Hand-placed river cross-sections follow the painted banks. Independent
## glints move downstream. Their projection broadens towards the viewer.
const COURSE := [
	Vector4(875, 577, 34, 0.4), Vector4(969, 589, 43, 0.5),
	Vector4(896, 603, 29, 0.6), Vector4(800, 624, 36, 0.7),
	Vector4(841, 645, 81, 0.92), Vector4(1010, 680, 140, 1.0),
	Vector4(1060, 714, 121, 1.1), Vector4(1044, 748, 70, 1.24),
	Vector4(957, 788, 116, 1.4), Vector4(951, 820, 84, 1.6),
	Vector4(919, 843, 58, 1.8)
]
var _clock := 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock = fposmod(_clock + delta, 20.0)
	queue_redraw()


func _draw() -> void:
	var phase := _clock / 4.0
	for i in 245:
		var t := fposmod(i * 0.618033989 + phase / 5.0, 1.0) * (COURSE.size() - 1)
		var k := floori(t)
		var at: Vector4 = COURSE[k].lerp(COURSE[k + 1], t - k)
		var x := at.x + sin(i * 48.31) * at.z
		var light := 0.5 + 0.5 * sin(TAU * (phase * (2 + i % 4) + i * 0.91))
		var length := roundf((2 + i % 13) * at.w * (0.7 + light))
		var tint := Color("ffe9a0") if i % 3 else Color("fc8655")
		draw_rect(Rect2(roundf(x), roundf(at.y), length, 2 if i % 4 else 3), Color(tint, light * 0.83))
	for i in 58:
		var x := 1014 + sin(i * 483.0) * (14 + i % 23)
		var y := 665 + fposmod(i * 103.0 + phase * 33, 165)
		var glow := 0.5 + 0.5 * sin(i + TAU * phase * 5)
		draw_rect(Rect2(roundf(x), roundf(y), 5 + i % 12, 2), Color(1, 0.98, 0.68, glow * 0.82))
