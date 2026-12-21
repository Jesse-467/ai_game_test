extends RefCounted
## 县寺三署。前堂主簿与公告由剧情层接待，街坊、书佐和车马分守两翼。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_records(book)
	_square(book)


static func _records(book: Cast) -> void:
	var cold := book.winter
	book.pair("西值房", "entry",
		Person.new("史均", "录事书佐", 5, [Vector2i(35, 24), Vector2i(32, 22), Vector2i(35, 26)],
			"乡里慢慢说。", "各乡老人上堂时总把斗笠抱在怀里，一面说话一面拍雪。写罢村名抬头，他脚下就积了一小滩水。" if cold else "今春来得最早的几个，往往还带着一锄头新土。有人拿它来问，这地算不算已耕过了。"),
		Person.new("何圭", "值房差役", 6, [Vector2i(37, 26), Vector2i(36, 23), Vector2i(32, 25)],
			"一户一户来。", "同村里有两位都叫何圭，一个是我，一个比我大三岁。找那位问事的，十个有八个都摸到这屋里来。"),
		"来人说他也姓何。", "先问问找哪一个何圭。")
	book.pair("东簿房", "cord",
		Person.new("宋方", "缀籍吏", 5, [Vector2i(60, 24), Vector2i(57, 23), Vector2i(61, 26)],
			"旧册摆这一排。", "这只木签拴在几十年前的簿子上，乡里还是那个乡里，字写得却和我祖父一样。"),
		Person.new("崔老", "管钥老人", 13, [Vector2i(62, 23), Vector2i(60, 22), Vector2i(62, 27)],
			"钥匙一串整好。", "大冷天手指僵，钥匙插不进锁孔，倒叫后生们瞧了一回热闹。" if cold else "春水多，簿册怕潮。我把往年的都从底层挪起来，倒翻出当年的一支旧笔。"),
		"这是谁的旧笔？", "支支都像是我的。")



static func _square(book: Cast) -> void:
	var cold := book.winter
	book.pair("榜前西廊", "reader",
		Person.new("蒋姑", "里中织妇", 7, [Vector2i(44, 36), Vector2i(41, 38), Vector2i(38, 36)],
			"替我再念一句。", "家里老人惦念着今年冬天过得慢。我出门前，他让我把看见的字一个不漏地背回去。" if cold else "识字的都去春耕，今儿换我来听人念。一遍记不住，便多听两遍。"),
		Person.new("郦蒙", "代读书生", 5, [Vector2i(42, 35), Vector2i(43, 38), Vector2i(39, 39)],
			"听不清再说。", "我放慢了念，有位老丈一句一句比着我念。说是回家后，得再讲给村里一院子人听。"),
		"这字要怎么念？", "是里名。您比我熟呢。")
	book.pair("东庭候亭", "bench",
		Person.new("郑姥", "候事老妇", 2, [Vector2i(54, 37), Vector2i(58, 39), Vector2i(59, 35)],
			"小杌有人坐么？", "檐下两张小杌就够。我带着一块旧毡，谁坐都能暖和些。" if cold else "今早说是只来问个事。一路碰见几个老邻居，东家一句西家一句，眼下倒忘了要问什么。"),
		Person.new("彭信", "扶老后生", 0, [Vector2i(56, 38), Vector2i(61, 37), Vector2i(62, 42)],
			"您扶着我。", "我背熟了要报的户名，走到堂前却紧张得说不出。阿母在后头轻轻推我一把，我便全想起来了。"),
		"你可还记得？", "阿母，您先坐下。")
	book.pair("南门里", "wheel",
		Person.new("吕庸", "送粮吏", 6, [Vector2i(42, 44), Vector2i(38, 43), Vector2i(41, 48)],
			"车辙结冰了。" if cold else "新泥打滑。", "各里的车一进门我就看轮子。轮子糊一层黄土是从北面来，带着芦花的多半走南津。"),
		Person.new("乔顺", "挽车人", 10, [Vector2i(39, 45), Vector2i(37, 48), Vector2i(34, 43)],
			"空车留一边。", "拉车的牛一进院子就想歇脚。今早雪深，它和我一样，迈一步都得使两步的劲。" if cold else "牛在家里耕田，今儿借了头驴来赶车。没走上半里，倒是它先认出了老东家。"),
		"卸完还走这一趟？", "回去捎上几个老乡。")
