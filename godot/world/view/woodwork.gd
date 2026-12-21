@tool
extends RefCounted
## Reusable rail and bridge sections. Upright posts have the same height
## on either isometric axis and the stringers follow the slope of the road.
const Iso = preload("res://world/iso.gd")


static func rail(canvas: CanvasItem, at: Vector2, across: bool, length: float, fence: bool = false) -> void:
	var span := Vector2.RIGHT if across else Vector2.DOWN
	var start := Iso.project(at - span * length / 2)
	var end := Iso.project(at + span * length / 2)
	var height := 53 if fence else 31
	var count := maxi(1, roundi(length / (10.0 if fence else 40.0)))
	for i in range(count + 1):
		var point := start.lerp(end, float(i) / count).round()
		var top := point - Vector2(0, height + (i % 2) * 2)
		canvas.draw_line(point, top, Color("312117"), 13)
		canvas.draw_line(point + Vector2(2, 0), top + Vector2(2, 1), Color("684130"), 7)
		canvas.draw_line(point + Vector2(-3, 0), top + Vector2(-3, 0), Color("ac7955"), 3)
		if fence:
			canvas.draw_colored_polygon(PackedVector2Array([top - Vector2(6, -1), top + Vector2(6, 1),
				top - Vector2(1, 12)]), Color("aa7244"))
		else:
			canvas.draw_rect(Rect2(top + Vector2(-6, -3), Vector2(12, 5)), Color("d5a665"))
	for h in [height * 0.73, height * 0.31]:
		var a := start - Vector2(0, h)
		var b := end - Vector2(0, h)
		canvas.draw_line(a, b, Color("372214"), 8)
		canvas.draw_line(a, b, Color("815137"), 5)
		canvas.draw_line(a - Vector2(0, 2), b - Vector2(0, 2), Color("cc985a"), 2)


static func bridge(canvas: CanvasItem, rect: Rect2) -> void:
	var x_path := rect.size.x >= rect.size.y
	var length := rect.size.x if x_path else rect.size.y
	var forward := Vector2.RIGHT if x_path else Vector2.DOWN
	var cross := Vector2.DOWN if x_path else Vector2.RIGHT
	var span := rect.size.y if x_path else rect.size.x
	for step in range(0, int(length), 10):
		var a := Iso.project(rect.position + forward * step)
		var b := Iso.project(rect.position + forward * step + cross * span)
		var plank := Iso.project(forward * 10)
		var shape := PackedVector2Array([a, a + plank, b + plank, b])
		var color := Color("a26637") if step % 20 == 0 else Color("915832")
		canvas.draw_colored_polygon(shape, color)
		canvas.draw_line(a, b, Color("4d3325"), 2)
		canvas.draw_line(a + plank * 0.17, b + plank * 0.17, Color("e6b479"), 1)
		for t in [0.09, 0.91]:
			canvas.draw_rect(Rect2(a.lerp(b, t) + plank * 0.52, Vector2(3, 3)), Color("3c2f29"))
	for sign_side in [-1, 1]:
		rail(canvas, rect.get_center() + cross * (span * 0.5 - 1) * sign_side, x_path, length)


## 西营失火后，封场用的短桩、麻绳和红布结按勘查区域即时收放。
static func cordon(canvas: CanvasItem, area: Rect2, view: Rect2, time: float) -> void:
	var corners := Iso.diamond(area)
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		var posts := ceili(a.distance_to(b) / 123.0)
		var crossbar := Vector2(0, 23)
		for index in posts:
			var foot := a.lerp(b, float(index) / posts).round()
			if not view.has_point(foot):
				continue
			var next := a.lerp(b, float(index + 1) / posts)
			var mid := foot.lerp(next, 0.5) - crossbar + Vector2(0, 9)
			var rope := PackedVector2Array([foot - crossbar, mid, next - crossbar])
			canvas.draw_polyline(rope, Color("371f16"), 4.0)
			canvas.draw_polyline(rope, Color("d49852"), 1.5)
			canvas.draw_line(foot, foot - Vector2(0, 32), Color("321d16"), 8)
			canvas.draw_line(foot, foot - Vector2(0, 31), Color("b37540"), 4)
			canvas.draw_rect(Rect2(foot - Vector2(5, 31), Vector2(10, 5)), Color("ecbd73"))
			var tail := mid + Vector2(sin(time * 4 + foot.x) * 3.5, 14)
			canvas.draw_line(mid, tail, Color("6c2018"), 9.0)
			canvas.draw_line(mid, tail, Color("ce4029"), 6.0)
