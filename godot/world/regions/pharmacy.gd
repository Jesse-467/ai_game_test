@tool
extends RefCounted
## 涿郡济生堂。院墙与返程门由地区层铺设，堂内外共用一条南北通道。
## 中央 x=46…48 从门槛直通大夫身前。后圃从两侧通廊绕入。

const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const S = District.Surface
const HALL := Rect2i(40, 29, 15, 9)
const ENTRY := 47


static func plan(m: District) -> void:
	_paving(m)
	m.hall(HALL, ENTRY, "pharmacy")
	_dispensary(m)
	_consultation(m)
	_sun_court(m)
	_garden(m)


static func _paving(m: District) -> void:
	# 先铺路再立屏、摆柜。paint 会重设格子的阻挡，不能盖到已摆好的家具。
	m.paint(Rect2i(38, 38, 20, 6), S.PATH)
	m.paint(Rect2i(38, 38, 19, 1), S.STONE)
	m.paint(Rect2i(38, 41, 19, 1), S.STONE)
	m.paint(Rect2i(45, 38, 5, 6), S.STONE)
	m.paint(Rect2i(46, 44, 3, 1), S.STONE)
	m.paint(Rect2i(38, 27, 19, 2), S.PATH)
	for x in [38, 55]:
		m.paint(Rect2i(x, 28, 2, 10), S.BOARD)
		m.gallery(x, 28, 10, true)


static func _dispensary(m: District) -> void:
	# 靠后墙陈列药屉与陶罐，长柜在大夫两侧断开，避免柜面遮住人物。
	m.prop("han_interior", 7, 42, 30, 2.4, 2.35, 2)
	for x in [45, 48]:
		m.prop("furnishings", 3, x, 30, 3.12, 2.68, 3)
	m.prop("han_interior", 3, 51.5, 30, 2.86, 2.4, 2)
	m.prop("furnishings", 4, 44.5, 33, 2.82, 2.42, 2)
	m.prop("furnishings", 4, 49.5, 33, 2.82, 2.42, 2).flip = true
	m.prop("furnishings", 6, 53, 31, 1.20, 1.53, 1)
	m.lights.append(Grid.at(53, 31))
	m.mark("济生堂", ENTRY, 34, "两张柜案之间留着一条过道。大夫从案后迎出来，袖口还沾着几片黄花。")


static func _consultation(m: District) -> void:
	m.prop("han_interior", 5, 42, 32, 2.65, 2.34, 2)
	m.prop("furnishings", 0, 42.5, 34, 2.34, 1.96, 2)
	m.prop("furnishings", 6, 41, 36, 1.14, 1.54, 1)
	m.lights.append(Grid.at(41, 36))
	m.mark("问诊席", 43, 35, "松纹屏风挡住穿堂风。几案上铺着竹简，末尾另记着几户赊欠的药钱。")
	# 东侧给候诊的街坊留一席，炉火与春茶随时节变化。
	m.prop("han_interior", 5, 53, 34, 2.35, 2.15, 1).flip = true
	m.prop("han_interior", 1 if m.winter else 0, 51.5, 35, 2.40, 2.04, 2)
	if m.winter:
		m.prop("furnishings", 8, 53, 36, 1.72, 1.43, 1)
		m.lights.append(Grid.at(53, 36))
	else:
		m.prop("market", 15, 53, 36, 1.43, 1.16, 1)


static func _sun_court(m: District) -> void:
	for x in [45, 49]:
		m.prop("han_interior", 8, x, 38, 1.78, 2.35, 1).flip = x == 49
		m.lights.append(Grid.at(x, 38))
	# 高低两排竹匾之间留出搬运与候药的空隙。
	for at in [Vector2(40.5, 39), Vector2(43.5, 39), Vector2(42.5, 42), Vector2(51.5, 40)]:
		m.prop("furnishings", 5, at.x, at.y, 2.68, 2.2, 2)
	m.mark("晒药庭", 44, 41, "竹匾里一边是新摊的叶子，一边是金黄的小花。药童提着空篮，在几架之间穿梭。")
	m.prop("market", 8, 56.5, 40, 2.45, 2.3, 2)
	m.prop("han_interior", 4, 54.5, 43, 2.72, 2.2, 2)
	m.lights.append(Grid.at(54, 43))
	if m.winter:
		m.prop("beside", 7, 57, 43, 2.3, 1.92, 2)
	else:
		m.prop("beside", 11, 57, 43, 2.0, 1.55, 2)
	m.tree(37, 43, 9, 3.72)
	m.prop("beside", 5 if m.winter else 0, 39, 44, 1.54, 1.19, 1)
	m.prop("furnishings", 7, 51, 44, 2.12, 2.15, 1)
	m.prop("beside", 5 if m.winter else 0, 52, 44, 1.49, 1.1, 1)


static func _garden(m: District) -> void:
	var shrub := 5 if m.winter else 0
	for x in [40, 50]:
		m.paint(Rect2i(x, 25, 5, 2), S.EARTH if m.winter else S.FIELD, true)
		for i in 5:
			var top := 25.25 if i % 2 == 0 else 25.72
			m.prop("beside", shrub, x + i, top, 1.44, 1.14)
			if i % 2 == 1:
				m.prop("beside", shrub, x + i + 0.43, 26.25, 1.10, 0.91)
	m.prop("beside", 6 if m.winter else 3, 37, 25, 4.35, 3.82, 1)
	m.prop("beside", 4 if m.winter else 1, 38, 26, 1.92, 1.56, 1)
	m.prop("market", 14, 58, 26, 2.68, 3.06, 1)
	m.prop("market", 13, 57, 27, 1.93, 1.9, 1)
	var note := "几垄土上覆着薄雪。篱边小树的红果还留了几颗，惹得雀儿来啄。"
	if not m.winter:
		note = "春水引到花圃，石缝里也钻出新芽。药农把写着草木名字的竹签一支支插回土里。"
	m.mark("百草后圃", 47, 27, note)
