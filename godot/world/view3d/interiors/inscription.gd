@tool
extends RefCounted
## 汉简和榜文按直排字序排入指定的三维物件，自右向左逐行，禁用输入和阴影。
const HAND = preload("res://art/fonts/Wenkai.ttf")


static func carve(root: Node3D, message: String, base: Vector3, size: Vector2, rows: int,
		tone: Color, loose := false) -> Label3D:
	var columns := ceili(message.length() / float(rows))
	var lines := PackedStringArray()
	for row in rows:
		var symbols := PackedStringArray()
		for column in range(columns - 1, -1, -1):
			var i := column * rows + row
			symbols.append(message[i] if i < message.length() else "　")
		lines.append(("　" if loose else " ").join(symbols))
	var type := Label3D.new()
	type.font = HAND
	type.font_size = 36
	type.outline_size = 0
	type.line_spacing = -1.0
	var block := "\n".join(lines)
	var bounds := type.font.get_multiline_string_size(block, HORIZONTAL_ALIGNMENT_CENTER, -1.0, type.font_size)
	type.pixel_size = minf(size.x / maxf(bounds.x, 1.0), size.y / maxf(bounds.y, 1.0))
	type.text = block
	type.modulate = tone
	type.position = base
	type.shaded = false
	type.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(type)
	return type
