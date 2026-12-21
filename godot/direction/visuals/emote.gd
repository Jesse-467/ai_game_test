extends RefCounted
## 气泡符号由像素字模绘制，不依赖操作系统的彩色 Emoji 字体。

const COLORS := {
	"!": Color("c23e29"), "?": Color("f8bc45"), "💢": Color("901d25"),
	"💦": Color("236ca6"), "💡": Color("fac956"), "🍺": Color("77371b"),
	"mist": Color("693c8f")
}
const GLYPHS := {
	"!": ["...www...", "...www...", "...www...", "...www...", "...www...", "....w....", ".........", "...www...", "...www..."],
	"?": ["..bbbbb..", ".bb...bb.", ".b....bb.", ".....bb..", "....bb...", "...bb....", ".........", "...bb....", "...bb...."],
	"💢": ["..ww.ww..", "..ww.ww..", "..ww.ww..", "www...www", ".........", "www...www", "..ww.ww..", "..ww.ww..", "..ww.ww.."],
	"💦": ["....c....", "....w....", "...wwc...", "...wwc..c", "..wwccc.w", "..wwccccc", ".wwccccc.", ".wwcccc..", "..cccc..."],
	"💡": ["...bbb...", "..bwwwb..", ".bwwwwwb.", ".bwwwwwb.", ".bewbewb.", "..bwwwb..", "...bbb...", "...www...", "...bbb..."],
	"🍺": ["..ww.ww..", ".wwwwwww.", "wwwwwwww.", ".wyyyywww", ".wywyww.w", ".wywyww.w", ".wywywwww", ".wyyyyw..", ".wwwwww.."],
	"mist": [".cc...cc.", "..cc.cc..", ".........", "..wwww...", ".w....w..", "w.w..w.ww", "w......w.", ".ww..ww..", "...ww...."]
}
const INKS := {"w": Color("fff5d5"), "b": Color("48291e"), "c": Color("8de7ff"), "y": Color("f7ab36"), "e": Color("d8942b")}


static func render(c: Control, head: Vector2, symbol: String, t: float, zoom: float) -> void:
	var hue: Color = COLORS.get(symbol, COLORS["!"])
	var letters: Array = GLYPHS.get(symbol, GLYPHS["!"])
	var b := clampf(t * 8.5, 0, 1)
	var bounce := 1.0 + 2.65 * pow(b - 1, 3) + 1.65 * pow(b - 1, 2)
	var extent := bounce * minf(1.0, (1.0 - t) * 6.0) * clampf(zoom, 1.0, 1.45)
	if extent <= 0.05:
		return
	var pos := head - Vector2(0, 22 * zoom + sin(PI * t) * 5.0)
	pos.y = maxf(30, pos.y)
	c.draw_set_transform(pos.round(), 0, Vector2.ONE * extent)
	_shape(c, 3, Color("18212c"))
	_shape(c, 1, Color("ffefd1"))
	_shape(c, 0, hue)
	for y in range(letters.size()):
		var row: String = letters[y]
		for x in range(row.length()):
			if INKS.has(row[x]):
				c.draw_rect(Rect2(x * 3 - 13, y * 3 - 13, 3, 3), INKS[row[x]])
	c.draw_set_transform(Vector2.ZERO)


static func _shape(c: Control, pad: int, color: Color) -> void:
	c.draw_rect(Rect2(-19 - pad, -13 - pad, 38 + pad * 2, 26 + pad * 2), color)
	c.draw_rect(Rect2(-15 - pad, -17 - pad, 30 + pad * 2, 34 + pad * 2), color)
	for i in range(3):
		c.draw_rect(Rect2(-5 + i * 2 - pad, 16 + i * 2, 10 - i * 4 + pad * 2, 2 + pad), color)
