@tool
extends RefCounted
## 涿县县寺。北面三间署屋，东西两廊，南门至主簿案前三格中道全程可行。
## 外墙与出入门由所在地区管理。此处只布置院内 x31..64、y19..50。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const COURT := Rect2i(40, 19, 15, 11)
const DUTY := Rect2i(31, 19, 8, 11)
const ARCHIVE := Rect2i(56, 19, 9, 11)


static func plan(m: District) -> void:
	_paving(m)
	_court(m)
	_duty_room(m)
	_archive(m)
	_courtyard(m)
	_entrance(m)


static func _paving(m: District) -> void:
	# 两翼廊顶不横跨前堂正门，进门可望见堂内的主簿与屏风。
	m.paint(Rect2i(31, 30, 34, 3), S.STONE)
	m.paint(Rect2i(32, 32, 4, 13), S.PATH)
	m.paint(Rect2i(59, 32, 4, 13), S.PATH)
	m.paint(Rect2i(43, 32, 9, 16), S.PATH)
	m.paint(Rect2i(34, 35, 27, 4), S.STONE)
	m.paint(Rect2i(32, 44, 31, 5), S.EARTH)
	m.paint(Rect2i(44, 30, 7, 15), S.STONE)
	m.paint(Rect2i(45, 44, 5, 7), S.STONE)
	m.gallery(32, 30, 11)
	m.gallery(52, 30, 11)
	for x in [33, 60]:
		m.paint(Rect2i(x, 32, 2, 11), S.STONE)
		m.gallery(x, 32, 11, true)


static func _court(m: District) -> void:
	m.hall(COURT, 47, "office")
	# 屏风与简架贴后墙，公案分居两侧，主簿 (47,23) 周围不设家具碰撞。
	m.prop("han_interior", 5, 45.5, 21, 3.9, 3.35, 3)
	m.prop("furnishings", 1, 42.5, 21, 2.55, 2.64, 2)
	m.prop("furnishings", 1, 51.5, 21, 2.55, 2.64, 2).flip = true
	m.prop("furnishings", 0, 43.5, 23, 2.65, 1.88, 2)
	m.prop("furnishings", 2, 50.5, 23, 2.75, 1.95, 2).flip = true
	m.prop("findings", 14, 51, 26, 2.35, 1.72, 2)
	_light(m, 42, 26)
	_light(m, 52, 24)
	m.mark("涿县前堂", 47, 24, "西边的案上摊着户籍，东边的烛火照亮一张舆图。两案之间，主簿正听乡人报上里名。")


static func _duty_room(m: District) -> void:
	m.hall(DUTY, 35, "office")
	m.prop("han_interior", 3, 33.5, 21, 2.95, 2.63, 2)
	m.prop("furnishings", 1, 36.5, 21, 2.35, 2.61, 2)
	m.prop("furnishings", 0, 33, 24, 2.25, 1.67, 1)
	_light(m, 37, 24)
	if m.winter:
		m.prop("furnishings", 8, 33, 27, 1.62, 1.41, 1)
		m.lights.append(Grid.at(33, 27))
	else:
		m.prop("han_interior", 0, 33, 27, 2.03, 1.55, 1)
	m.mark("西值房", 35, 25, "来人报一句，书佐便记一句。墨迹未干的简牍依次摆开，靠门的几枚只写着村名。")


static func _archive(m: District) -> void:
	m.hall(ARCHIVE, 60, "office")
	for x in [58.5, 61.5]:
		m.prop("furnishings", 1, x, 21, 2.76, 2.73, 2)
	m.prop("han_interior", 7, 62.5, 24, 2.47, 2.55, 2).flip = true
	m.prop("furnishings", 2, 58.5, 25, 2.42, 1.81, 2)
	m.lights.append(Grid.at(58, 25))
	m.prop("props", 5, 63, 27, 1.76, 1.36, 1)
	m.mark("东簿房", 60, 25, "卷好的简册分架安放，编绳下压着小木签。靠窗那卷翻得最勤，边角都磨圆了。")


static func _courtyard(m: District) -> void:
	# 榜文停在 (50,36)，刻石向北退一格。院中横道东西皆可近前读榜。
	var post := m.point("zhuo_notice")
	m.landmark("notice", Rect2i(post + Vector2i(-1, -1), Vector2i(3, 1)), true, int(m.winter), "zhuo_notice")
	m.mark("县寺榜前", 50, 36, "新榜就在青石道旁。有人踮脚看字，也有人把听来的话复述给身旁的老人。")
	m.prop("cloisters", 7, 39, 34, 3.8, 3.32, 3, 2)
	m.prop("market", 8, 55, 34, 2.72, 2.54, 2, 2)
	m.mark("西廊钟下", 39, 36, "檐下的铜钟映出一线微光。有人刚把两只小杌挪到廊边，让远道来的乡亲歇脚。")
	m.prop("cloisters", 6, 55, 42, 4.07, 3.64, 3, 2)
	m.mark("东庭候亭", 56, 43, "席上还留着坐过的浅痕。有人低声把要说的话练了一遍，才起身往前堂去。")
	m.paint(Rect2i(37, 40, 4, 3), S.BOARD)
	m.prop("han_interior", 1, 38.5, 41, 2.45, 2.03, 2)
	m.prop("furnishings", 7, 42, 41, 2.16, 2.42, 1)
	for point in [Vector2i(37, 34), Vector2i(42, 33), Vector2i(58, 34),
			Vector2i(36, 42), Vector2i(58, 42)]:
		m.tree(point.x, point.y, 11, 3.24)
	for x in [43, 51]:
		_lantern(m, x, 32, x > 47)
		m.prop("market", 13 if m.winter else 15, x, 39, 1.56, 1.38, 1)


static func _entrance(m: District) -> void:
	# 门前等候与送粮分居两旁，(47,47) 入口旁留给转身与出入。
	for x in [44, 50]:
		_lantern(m, x, 48, x > 47)
		m.prop("props", 14, x, 44, 1.41, 2.27, 1).flip = x > 47
	m.prop("market", 4, 55, 46, 3.08, 2.42, 3, 2)
	m.prop("props", 4, 58, 47, 1.97, 1.54, 1)
	m.prop("props", 5, 61, 46, 2.33, 1.72, 2)
	m.prop("findings", 12, 35, 46, 3.06, 2.68, 3, 2).flip = true
	m.prop("traces", 2, 38, 47, 1.57, 1.47, 1)
	m.mark("县寺南门", 47, 47, "来往车马歇在门内两侧。循石道直行是前堂，左有值房，右有簿房。")
	m.mark("东庭车场", 56, 47, "车辙边散着几粒黍米。赶车人把松开的麻绳又绕了一圈。")


static func _light(m: District, x: int, y: int) -> void:
	m.prop("furnishings", 6, x, y, 1.16, 1.39, 1)
	m.lights.append(Grid.at(x, y))


static func _lantern(m: District, x: int, y: int, flip: bool) -> void:
	m.prop("han_interior", 8, x, y, 1.97, 2.15, 1).flip = flip
	m.lights.append(Grid.at(x, y))
