extends RefCounted
## 荒祠不设常驻香客。仅南侧林缘有经过的拾柴人，院内、机关甬道和密室保持无人。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_path(book)


static func _path(book: Cast) -> void:
	var opened := book.has("FLAG_T2_SHRINE_OPEN") and not book.has("FLAG_T2_DECODED")
	book.pair("祠外林径", "load",
		Person.new("高杞", "行脚樵夫", 0, [Vector2i(38, 63), Vector2i(34, 65), Vector2i(29, 65)],
			"雨又密了。", "这片林子离家远，柴好捡。祠堂荒了许多年，我们向来不进门打扰先人。"),
		Person.new("魏仲", "结绳老汉", 13, [Vector2i(40, 65), Vector2i(36, 67), Vector2i(30, 63)],
			"捆紧，莫散了。", "新绳经雨一浸就发沉。回去路上，得隔一阵把它换个肩头。"),
		"天色还早吧？", "早，别叫雨留住。")
	if opened:
		book.alarm("load", "打雷了？", "别待树下！",
			"轰隆一声，我还当头顶的老树断了。", "雨声里混着别的响动。捡够了就回吧。", true)
