@tool
extends RefCounted
## 北海沿岸，港汊进入城下，过木桥后分向邮亭、郡府和章表案。
const District = preload("res://world/district.gd")
const S = District.Surface


static func plan(m: District) -> void:
	m.paint(Rect2i(45, 10, 6, 57), S.STONE)
	m.paint(Rect2i(19, 29, 51, 9), S.STONE)
	m.paint(Rect2i(24, 41, 48, 7), S.PATH)
	m.paint(Rect2i(72, 0, 24, 72), S.WATER, true)
	m.paint(Rect2i(8, 49, 66, 7), S.WATER, true)
	for x in [30, 48, 65]:
		m.bridge(Rect2i(x - 2, 48, 5, 9))
		m.lamp(x - 3, 57)
	for y in [22, 34, 45, 58]:
		m.paint(Rect2i(69, y, 14, 3), S.BOARD)
		m.rail(71, y, 5)
		m.lamp(81, y + 2)
	m.building("landmarks", 0, 48, 22, 13, "北海郡府")
	m.hall(Rect2i(53, 23, 14, 10), 60, "office")
	m.landmark("study_desk", Rect2i(57, 25, 4, 1))
	m.landmark("scroll_shelf", Rect2i(62, 24, 3, 1))
	m.gallery(34, 31, 8)
	m.landmark("study_desk", Rect2i(36, 32, 4, 1))
	m.building("borough", 3, 32, 27, 7, "邮亭")
	m.prop("landmarks", 1, 48, 40, 9, 5)
	for x in [28, 36, 60]:
		m.landmark("cart", Rect2i(x, 43, 2, 3))
		m.building("borough", 2, x, 62, 7)
		m.tree(x + 4, 63, 9, 3.2)
	var harbour := {11: District.Trade.CLOTH, 17: District.Trade.FISH, 23: District.Trade.WINE, 29: District.Trade.PULSE}
	for x: int in harbour:
		m.building("borough", 1, x, 14, 5)
		m.landmark("stall", Rect2i(x, 19, 4, 2), true, harbour[x])
	m.mark("北海津", 48, 56, "风从港汊里钻出来，桅上缆绳一下一下敲着木柱。")
	m.mark("州驿", 48, 44, "文吏捧着两只漆匣匆匆过桥，走时连车轼都没扶稳。")
	m.mark("郡府书房", 59, 27, "书架上分门别类列着青州诸郡往来的章表。")
