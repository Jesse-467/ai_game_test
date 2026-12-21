extends RefCounted
## 战场字效只描字，不盖住战场。招式名占施术者原姓名位置，伤害数字停留在肩侧。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Figure = preload("res://battle/view/battle_figure.gd")
const Readout = preload("res://battle/view/seat_readout.gd")
const Spell = preload("res://battle/view/skill_fx.gd")
const Brush = preload("res://battle/view/battle_strokes.gd")
const FLOAT_DURATION := 0.86
const INK := Color("140c0b")
const CRIMSON := Color("ff3525")
const RIM := Color("fff2c9")


static func technique(c: Control, font: Font, cast: Spell) -> void:
	var age := cast.elapsed
	if age > Figure.CAST_LABEL_END:
		return
	var alpha := 1.0 - smoothstep(0.55, Figure.CAST_LABEL_END, age)
	var length := cast.caption.length()
	# 最长七字。笔画只向内收放，避免首行压住军旗、后两行盖住前一人的真气。
	var px := clampi(floori((Readout.EXTENT.x - 20) / maxf(1.0, length)), 14, 24)
	while px > 14 and font.get_height(px) > 24.0:
		px -= 1
	var span := float(length * px)
	var mid := cast.origin - Readout.EXTENT * 0.5 + Readout.NAME.get_center() + Vector2.DOWN * 4
	var sweep := smoothstep(0, 0.25, age)
	var start := mid + Vector2(-span * 0.52, 10)
	var finish := start + Vector2(span * 1.04 * sweep, -3)
	Brush.streak(c, start, finish, 2.8, Color(cast.glow, 0.68 * alpha))
	for i in length:
		var t := smoothstep(i * 0.031, 0.14 + i * 0.031, age)
		if t <= 0.0:
			continue
		var letter := cast.caption.substr(i, 1)
		var center := mid + Vector2((i + 0.5) * px - span * 0.5, 0)
		center += Vector2(-5, 2) * (1.0 - t)
		var size := roundi(px * (0.78 + 0.22 * sin(t * PI * 0.5)))
		var tint := Color("ffe59e").lerp(Color.WHITE, 1.0 - t)
		_glyph(c, font, letter, center, size, Color(tint, t * alpha), cast.glow.darkened(0.58), 4)


static func burst(c: Control, font: Font, announcement: Dictionary) -> void:
	var alpha := 1.0 - smoothstep(0.67, 0.86, announcement.age)
	var tone := Color(Paint.tone(announcement.tone), alpha)
	# 画布只覆盖双方阵位。破阵文字留在首行中部，不随头栏或底栏高度偏移。
	var center := Vector2(c.size.x * 0.5, c.size.y * 0.14 - (1.0 - smoothstep(0, 0.13, announcement.age)) * 9.0)
	if announcement.broken:
		_glyph(c, font, "破 阵", center, 48, tone, Color("9a361b"), 6)
		center.y += 48
	var rect := Rect2(center - Vector2(103, 23), Vector2(206, 46))
	var value: String = announcement.text
	if value.length() <= 11:
		Paint.line(c, value, rect, 22, tone, HORIZONTAL_ALIGNMENT_CENTER, font, true)
	else:
		# 首轮战况与蓄力提示可比中央空隙宽，按实字分行，不延伸到两翼姓名。
		var parts := ceili(value.length() / 10.0)
		var count := ceili(float(value.length()) / maxf(1, parts))
		for i in parts:
			Paint.line(c, value.substr(i * count, count), Rect2(rect.position + Vector2(0, i * 22),
				Vector2(rect.size.x, 22)), 19, tone, HORIZONTAL_ALIGNMENT_CENTER, null, true)


static func _glyph(c: Control, font: Font, value: String, center: Vector2, px: int, fill: Color,
		edge: Color, thickness: int) -> void:
	var origin := Vector2(center.x - 96, center.y + 0.5 * (font.get_ascent(px) - font.get_descent(px))).round()
	c.draw_string_outline(font, origin + Vector2(1, 2), value, HORIZONTAL_ALIGNMENT_CENTER,
		192, px, thickness, Color(INK, fill.a * 0.94))
	c.draw_string_outline(font, origin, value, HORIZONTAL_ALIGNMENT_CENTER,
		192, px, 3, Color(edge, fill.a))
	c.draw_string(font, origin, value, HORIZONTAL_ALIGNMENT_CENTER, 192, px, fill)


## 沿用命中事件传来的实际扣血值。暴击、反击、盾抵等前缀单独排，不能用面板威力猜伤害。
static func floating(event: Dictionary, at: Vector2i, previous: Vector2i) -> Dictionary:
	var raw: String = event.text
	var split := raw.rfind("-")
	var damage := split >= 0 and raw.substr(split).is_valid_int() and int(raw.substr(split)) < 0
	return {
		"origin": at, "previous": previous, "age": 0.0, "side": event.side, "unit_id": event.unit_id,
		"damage": damage, "prefix": raw.left(split).strip_edges() if damage else "",
		"text": raw.substr(split) if damage else raw, "tone": event.tone,
	}


static func group(c: Control, lines: Array, band: Rect2, shift: Vector2) -> void:
	var count := lines.size()
	var columns := 2 if count > 5 else 1
	var rows := ceili(count / float(columns))
	var pitch := minf(54.0, (band.size.y - 5.0) / rows)
	var width := band.size.x / columns
	var rise := minf(18.0, band.size.y - pitch * rows)
	var age: float = lines[0].age
	var base := band.get_center() + shift * (1.0 - smoothstep(0.0, Figure.RECOIL, age))
	base.y += rise * (0.5 - smoothstep(0, FLOAT_DURATION, age))
	for i in count:
		var entry: Dictionary = lines[i]
		var alpha := 1.0 - smoothstep(0.58, FLOAT_DURATION, entry.age)
		var row := floori(i / float(columns))
		var at := base + Vector2((i % columns - columns * 0.5) * width, (row - rows * 0.5) * pitch)
		var lane := Rect2(at, Vector2(width, pitch)).grow_individual(-1, 0, -1, 0)
		if entry.damage:
			_damage(c, entry, lane, alpha)
		else:
			var value: String = entry.text
			if width < 110.0:
				value = value.replace(" · ", "").replace(" ", "")
			Paint.line(c, value, lane, clampi(floori(pitch - 4), 12, 25),
				Color(Paint.tone(entry.tone), alpha), HORIZONTAL_ALIGNMENT_CENTER, null, true)


static func _damage(c: Control, entry: Dictionary, lane: Rect2, alpha: float) -> void:
	var font := c.get_theme_default_font()
	var box := lane
	if not entry.prefix.is_empty():
		var prefix: String = entry.prefix
		var heading := lane
		if lane.size.y >= 48 and lane.size.x < 140:
			heading.size.y = 18
			box = lane.grow_individual(0, -18, 0, 0)
		else:
			var px := clampi(floori(lane.size.y - 4), 12, 17)
			var needed := ceilf(font.get_string_size(prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
			var reserve := font.get_string_size(entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 7
			heading.size.x = minf(needed, lane.size.x - reserve)
			if heading.size.x < 30:
				# 极密集反震时保留每次扣血数字，来源仍由战报逐次记录。
				prefix = prefix.left(1)
			var inset := maxf(0, heading.size.x + 4.0)
			box = lane.grow_individual(-inset, 0, 0, 0)
		if heading.size.x >= 12:
			Paint.line(c, prefix, heading, clampi(floori(heading.size.y - 2), 12, 17),
				Color(Paint.tone(entry.tone), alpha), HORIZONTAL_ALIGNMENT_CENTER, null, true)
	var pop := sin(PI * minf(1, entry.age / 0.18))
	var px := clampi(roundi(box.size.y * (0.74 + 0.15 * pop)), 12, 45)
	while px > 12 and (font.get_string_size(entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.size.x - 5.0
			or font.get_height(px) > box.size.y):
		px -= 1
	_glyph(c, font, entry.text, box.get_center(), px, Color(CRIMSON, alpha), RIM, 5 if px >= 22 else 3)
