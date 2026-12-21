@tool
extends RefCounted
## 客栈的地板和两面后墙独立于家具和道具。后院经过的人先画，再由墙檐遮住。
const Iso = preload("res://world/iso.gd")
const Library = preload("res://art/art_library.gd")
const ROOM := Rect2(1600, 1120, 600, 280)
const ROOF_RECT := Rect2(209, 1057, 1380, 1240)
const SHELL := Rect2(243, 1380, 1304, 918)


static func behind(at: Vector2) -> bool:
	if at.x >= ROOM.end.x or at.y >= ROOM.end.y or ROOM.has_point(at):
		return false
	return SHELL.grow(64).has_point(Iso.project(at))


static func hidden(position: Vector2, viewer: Vector2) -> bool:
	if ROOM.has_point(position):
		return not ROOM.grow(100).has_point(viewer)
	if behind(viewer) or not behind(position):
		return false
	var spot := Iso.project(position)
	var peak := Iso.tile(40.2, 28.4)
	var base := peak.y + absf(spot.x - peak.x) * Iso.SLOPE
	return spot.y < base and spot.y > base - 270


static func paint(canvas: Node2D, art: Library, winter: bool) -> void:
	var inn := art.sheets.image("iso_inn" if winter else "iso_inn_spring")
	var nw := Iso.tile(40.2, 28.4)
	var sw := Iso.tile(40.2, 34.9)
	var se := Iso.tile(54.8, 34.9)
	var ne := Iso.tile(54.8, 28.4)
	var tex := inn.get_size()
	var left := Vector2(50, 637)
	var back := Vector2(445, 456)
	var right := Vector2(1462, 721)
	var front := Vector2(992, 950)
	var vtop := Vector2(0, -315)
	var anchors := [sw + Vector2(-41, 19), nw, ne + Vector2(62, 31)]
	var samples := [Vector2(0, 660), back, Vector2(1536, 741)]
	for i in 2:
		var a: Vector2 = anchors[i]
		var b: Vector2 = anchors[i + 1]
		var u: Vector2 = samples[i]
		var v: Vector2 = samples[i + 1]
		var rim := PackedVector2Array([a, a + vtop, b + vtop, b])
		var uvs := PackedVector2Array([u / tex, (u - Vector2(0, 451)) / tex, (v - Vector2(0, 451)) / tex, v / tex])
		canvas.draw_colored_polygon(rim, Color.WHITE, uvs, inn)
	var floor_corners := PackedVector2Array([sw, nw, ne, se])
	var floor_uvs := PackedVector2Array([left / tex, back / tex, right / tex, front / tex])
	canvas.draw_colored_polygon(floor_corners, Color.WHITE, floor_uvs, inn)
	for e in [[sw, se], [ne, se]]:
		canvas.draw_line(e[0], e[1], Color("3e2421"), 12.0)
		canvas.draw_line(e[0], e[1], Color("ad5b2a"), 7.0)
		canvas.draw_line(e[0] - Vector2(0, 4), e[1] - Vector2(0, 4), Color("f6a04e"), 2.0)
	_door(canvas, art, winter)


static func _door(canvas: Node2D, art: Library, winter: bool) -> void:
	var doorway := Iso.tile(40.25, 32.0)
	var entrance := PackedVector2Array([doorway + Vector2(-80,-135), doorway + Vector2(82,-216),
		doorway + Vector2(82,-40), doorway + Vector2(-80,41)])
	canvas.draw_colored_polygon(entrance, Color("251a18"))
	var view := art.sheets.image("inn_winter" if winter else "inn_spring")
	canvas.draw_colored_polygon(entrance, Color("939dc0"), PackedVector2Array([
		Vector2(0.07,0.33), Vector2(0.148,0.33), Vector2(0.148,0.53), Vector2(0.07,0.53)]), view)
	canvas.draw_polyline(entrance, Color("3e2015"), 7.0)
	for offset in [Vector2(-80, 41), Vector2(82,-40)]:
		canvas.draw_line(doorway + offset, doorway + offset + Vector2(0, -183), Color("7a3925"), 12)
	canvas.draw_line(entrance[0], entrance[1], Color("cd7845"), 6)
