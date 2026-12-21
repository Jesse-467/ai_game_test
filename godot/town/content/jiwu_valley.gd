extends RefCounted
## 己吾山外守着驮队和猎户，酒棚只占东檐，北涧兽径与追兵夹道不放闲人。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_foothill(book)
	_creek(book)


static func _foothill(book: Cast) -> void:
	var safe := book.has("FLAG_T2_DIANWEI_JOINED")
	book.pair("入山口", "bamboo",
		Person.new("谷梁", "入山篾匠", 9, [Vector2i(43, 61), Vector2i(41, 58), Vector2i(38, 55)],
			"砍细竹，留粗竹。", "昨日孩子还不肯出门，今早就要随我上山。看来猎户们报的好消息，传得真快。" if safe else "山里安静过头了。这几日不敢走得太远，就在林子外边挑几根细竹。"),
		Person.new("何汀", "背篓客", 0, [Vector2i(40, 62), Vector2i(38, 58), Vector2i(35, 56)],
			"竹篓往这边放。", "空篓里有只蝉，带着它走了半里地。还以为今年这片竹子都学会唱歌了。"),
		"这根能折么？", "我来，莫伤着手。")
	book.pair("山脚车辙", "pack",
		Person.new("柳大", "驮货脚夫", 10, [Vector2i(52, 60), Vector2i(56, 60), Vector2i(55, 55)],
			"卸下两袋先。", "上坡我替骡子扛半袋，下坡它替我担。算来我俩做了六年同伴，它倒比从前壮实了。"),
		Person.new("申木", "车工", 9, [Vector2i(54, 62), Vector2i(58, 59), Vector2i(57, 54)],
			"车辕落地再抬。", "这趟送的全是陶瓮，晃一下便叮当作响。我宁可听它们响，也怕忽然没了声。"),
		"瓮口堵住了？", "用的全是旧草履。")
	book.pair("溪南林地", "charcoal",
		Person.new("胡艾", "卖炭女", 1, [Vector2i(38, 48), Vector2i(35, 46), Vector2i(32, 43)],
			"干炭别淋水。", "每次下山卖炭，我娘都说，摸摸脸，别顶着两撇黑胡子去见人。"),
		Person.new("沈童", "拾柴娃", 3, [Vector2i(40, 47), Vector2i(33, 45), Vector2i(31, 41)],
			"我捡的柴最干。", "大姊教我用炭在石头上画小鹿。经雨一淋，鹿跑了，石头倒还是黑的。"),
		"脸上有煤灰么？", "像个山大王。")



static func _creek(book: Cast) -> void:
	var rush := book.has("FLAG_T2_TRAPS_STARTED") and not book.has("FLAG_T2_PURSUIT_WON")
	var settled := book.has("FLAG_T2_DIANWEI_JOINED")
	book.pair("酒棚东檐", "host",
		Person.new("董媪", "酒棚主人", 2, [Vector2i(68, 31), Vector2i(72, 31), Vector2i(74, 28)],
			"碗别摔了。", "有人说那壮士一走，棚里得省下好些酒。我倒情愿他多来几次，人来得越齐，棚里越热闹。" if settled else "壮汉在我这里喝酒，碗口总要崩掉一块。他还不服气，叫我换大碗。"),
		Person.new("顾满", "酒棚小二", 14, [Vector2i(71, 30), Vector2i(73, 26), Vector2i(75, 24)],
			"水汽大，手滑。", "客人总在问山路，我便在案上画了一遍。可我娘拿布一抹，路又没了。", "新坛还没开。"),
		"缺口的几只？", "还能用的都拿来了。")
	book.pair("西溪岸", "fish",
		Person.new("丁蓑", "打鱼汉", 8, [Vector2i(39, 42), Vector2i(35, 40), Vector2i(30, 40)],
			"小鱼放回去。", "昨夜水涨了两寸，搁在石头上的草帽漂下去好远。一早我还得沿溪找帽子。"),
		Person.new("曹菱", "收网人", 1, [Vector2i(41, 44), Vector2i(37, 42), Vector2i(31, 43)],
			"网里又兜着叶子。", "孩子问我能不能网到月亮。我把网举起来给他看，满网的水珠，哪一颗不是？"),
		"帽子找着了？", "让水鸭占了。")
	book.pair("山腰旧径", "hunters",
		Person.new("金钺", "巡山猎户", 16, [Vector2i(49, 28), Vector2i(52, 26), Vector2i(54, 23)],
			"山里的鸟又叫了。" if settled else "别离开大路。", "前几日不敢让人进山。今早第一拨上山的，竟是那些背着空筐捡松果的娃娃。" if settled else "猎物少了，脚印也少了。山里人靠山吃饭，最知道什么时候该把门拴好。"),
		Person.new("惠伯", "守林老人", 13, [Vector2i(51, 30), Vector2i(49, 25), Vector2i(52, 23)],
			"慢点走，有苔。", "年轻时我半天走遍这片林子。如今从树下到溪边，路虽不长，一路能停下歇三回。"),
		"还走得动？", "比你稳当。")
	if rush:
		book.alarm("host", "吹了灯，收碗！", "娘，离开棚边！",
			"酒案碰翻不要紧，可别让打马的人冲到门口。", "碗都搁筐里，等这阵声响过去再收拾。", true)
		book.alarm("hunters", "有马队过溪！", "都往里站！",
			"石头缝里走马，谁还跑这样快？", "山道狭窄。人一多，最要紧的是留神脚边。", true)
