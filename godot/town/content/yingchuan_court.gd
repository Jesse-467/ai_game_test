extends RefCounted
## 颍川夜审。居民隔着外圈木栏候信，衙役在两厢执更，不靠近监斩台。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_townsfolk(book)
	_bailiffs(book)


static func _townsfolk(book: Cast) -> void:
	var free := book.has("FLAG_XUSHU_FREE")
	var left := book.has("FLAG_T4_COURT_DECLINED")
	book.pair("南门外", "lamps",
		Person.new("马迢", "掌灯人", 14, [Vector2i(42, 60), Vector2i(36, 60), Vector2i(33, 63)],
			"灯芯要尽了。", "他走下来的时候脚还有些软。左右都有人扶着，我便没再提灯追上去。" if free else "长街上难得有这么多人一夜不回家。提灯问一声找谁，十个里头有九个不肯说。", "这边有光。"),
		Person.new("梁萱", "城西织妇", 1, [Vector2i(40, 61), Vector2i(38, 64), Vector2i(36, 62)],
			"灯给我留一盏。", "给我照一照路吧，早该回去了。还有人在家里等消息呢。" if left else "我家小儿读书不成，那位先生教他认了自己的姓。小儿今日抱着字板来等他。"),
		"冷么？换我来提灯。", "我手不冷，灯罩倒烫。")
	book.pair("南门外", "sticks",
		Person.new("台翁", "作杖老人", 13, [Vector2i(50, 60), Vector2i(56, 59), Vector2i(59, 63)],
			"慢些，地下滑。", "这几年我做的手杖多半送给了老邻居。偶尔在街上碰见，隔着人堆，先认出那根杖。"),
		Person.new("何氏", "奉母妇人", 7, [Vector2i(53, 59), Vector2i(61, 60), Vector2i(56, 65)],
			"借根手杖吧。", "娘说听见铁索落地那一声，悬了一夜的心，总算也跟着落地了。" if free else "阿母想来送人。我劝她在家里等，她却说宁愿站一宿，躺下更睡不着。"),
		"老人家多高？", "站直了，到我眉毛。")
	book.pair("南栏西", "petition",
		Person.new("任详", "代书人", 5, [Vector2i(40, 52), Vector2i(34, 51), Vector2i(29, 54)],
			"字签在这里。", "写到一半街上就静了。还剩半张笺，我想留着。" if left else "平日替人写家书，写到伤心处常要代落几滴泪。今儿求我写字的都只肯留个姓名。", "姓名慢慢讲。"),
		Person.new("周媪", "候信老妇", 2, [Vector2i(37, 53), Vector2i(31, 52), Vector2i(26, 55)],
			"我也能按个印。", "我不识字，只认得自家门檐上那排瓦。写了街巷，请再添一句，门上新换了三片瓦。"),
		"您还有话么？", "没了。劳烦写端正些。")
	book.pair("南栏东", "tea",
		Person.new("薛莲", "茶棚主人", 7, [Vector2i(59, 53), Vector2i(64, 51), Vector2i(68, 55)],
			"长凳收了。", "木凳碍事都叠在角落。大伙儿一站就是大半夜，手边那盏凉透了也没人动。"),
		Person.new("田福", "拾盏小厮", 14, [Vector2i(56, 51), Vector2i(61, 55), Vector2i(65, 54)],
			"盏先搁在地上。", "刚才听见好多人叫好，吓得我把茶洒在鞋上。掌柜说算了，没烫着人就是。" if free else "我在这里收空盏，照理早就收完了。一个个都往里瞧，叫也叫不应。"),
		"还有几只没还？", "西边三只，东边两只。")
	if book.has("FLAG_T4_EXECUTION_DOWN") and not free:
		book.alarm("petition", "快让条路！", "别挤，别挤！",
			"我把席子折起来，先让人过去。谁掉了东西，回头再来认。", "我这把骨头不怕挤，别挤着前头抱娃娃的。", true)
		book.alarm("tea", "先放下！", "当心碎瓷！",
			"木凳全撤到角落了，有伤着的先坐！", "茶盏不管了，别在乱脚底下捡！", true)



static func _bailiffs(book: Cast) -> void:
	var decree := book.has("FLAG_T4_XUSHU_POLITICAL")
	var open := book.has("FLAG_T4_COURT_REACHED") and not book.has("FLAG_T4_COURT_DONE")
	book.pair("郡署西厢", "watch",
		Person.new("蔺升", "值更差役", 6, [Vector2i(24, 39), Vector2i(20, 42), Vector2i(22, 46)],
			"更牌收齐。", "上头叫人重抄公文。上一卷墨还没干，我跑得靴底都开了。" if decree else "更牌一天传过几双手，原来的朱漆早磨没了，如今得看绳结才认得清。"),
		Person.new("穆安", "守门卒", 16, [Vector2i(21, 37), Vector2i(19, 32), Vector2i(24, 32)],
			"闲人退后。", "我初领这身衣裳，娘说看着威风。今儿穿着守到天明，只觉着沉。"),
		"点过几遍更了？", "三遍，头遍是你敲的。")
	book.pair("郡署东厢", "register",
		Person.new("公乘", "郡署小吏", 5, [Vector2i(69, 43), Vector2i(73, 44), Vector2i(75, 46)],
			"缺一支笔。", "出入的差役人人按名画记。我看着那一条条墨痕，只盼他们早些把笔放下。"),
		Person.new("廖秋", "看守", 6, [Vector2i(72, 41), Vector2i(75, 37), Vector2i(71, 34)],
			"闲杂莫近。", "靴底硌了块小石子，这么多人盯着，我竟不敢弯腰去掏。"),
		"借借你腰间那支。", "先说好，笔尖早秃了。")
	if open:
		book.alarm("watch", "看紧人群！", "栏后候着！",
			"掌灯也好，送衣也好，今夜一概不许在台边聚着。", "站在外头瞧瞧吧，离近了有什么好看的。")
		book.alarm("register", "点齐了么？", "留心阶下！",
			"名册上头少一个画记，也得从头再点。", "别在我面前来回地晃，衙门口今日人人都绷紧了弦。")
