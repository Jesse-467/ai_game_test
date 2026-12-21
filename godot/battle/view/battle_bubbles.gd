extends RefCounted
## 战中短话只在本方空隙出现。优先说话者头顶，若站满则向两侧或下一行借位。
## 只借用空地排字，不画落点、轮廓或连线。
const Board = preload("res://battle/view/board.gd")
const Speech = preload("res://ui/speech.gd")
const Paint = preload("res://battle/view/paint.gd")
const SIZE := 17
const PAD := 24.0
const FLAGS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
var _paper := Speech.paper()
var board: Board


func paint(c: Control, side: String, bubble: Dictionary, occupied: Dictionary) -> void:
	var origin: Vector2 = occupied.get(bubble.id, board.center_of(side, bubble.origin))
	var name: String = bubble.name.get_slice("（", 0)
	var text: String = "%s　%s" % [name, bubble.text]
	var font := c.get_theme_default_font()
	var want := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + PAD)
	var box := _lane(font, side, origin, text, want, occupied)
	if not box.has_area():
		return
	var alpha := clampf((bubble.duration - bubble.age) * 6.0, 0, 1)
	Speech.draw_bubble(c, _paper, box, origin.x, alpha)
	var body := box.grow(-PAD * 0.5)
	var baseline := body.position + Vector2(0, font.get_ascent(SIZE))
	c.draw_multiline_string(font, baseline.round(), text, HORIZONTAL_ALIGNMENT_CENTER, body.size.x,
		SIZE, -1, Color(Paint.DARK, alpha), FLAGS)


func _lane(font: Font, side: String, speaker: Vector2, text: String, want: float, present: Dictionary) -> Rect2:
	var result := Rect2()
	var best := INF
	var area := board.side_area(side)
	var target := speaker - Vector2(0, 116)
	var occupied := present.values()
	for row in 3:
		for col in 3:
			var seat := board.seat_area(side, Vector2i(col, row))
			var mid := seat.get_center()
			if mid in occupied:
				continue
			var left := area.position.x + 3
			var right := area.end.x - 3
			for actor: Vector2 in occupied:
				if not is_equal_approx(actor.y, mid.y):
					continue
				if actor.x < mid.x:
					left = maxf(left, actor.x + seat.size.x * 0.5 + 5)
				else:
					right = minf(right, actor.x - seat.size.x * 0.5 - 5)
			var width := minf(right - left, want)
			if width < 70.0:
				continue
			var line_size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width - PAD, SIZE, -1, FLAGS)
			var height := ceilf(line_size.y) + PAD
			if height > seat.size.y - 10.0:
				continue
			var x := clampf(speaker.x - width * 0.5, left, right - width)
			var y := clampf(target.y - height * 0.5, seat.position.y + 4.0, seat.end.y - 6.0 - height)
			var box := Rect2(roundf(x), roundf(y), width, height)
			var cost := target.distance_to(box.get_center()) + maxf(0.0, want - width) * 0.26
			if cost < best:
				best = cost
				result = box
	return result
