extends RefCounted
## 雪夜陈留。桥西遗民避入林缘，桥东军中备衣备席，双方绝不跨桥。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_woods(book)
	_eastern_camp(book)


static func _woods(book: Cast) -> void:
	var broken := book.has("FLAG_T5_BRIDGE_BROKEN")
	book.pair("驿路南", "sledge",
		Person.new("武俭", "赶骡脚夫", 10, [Vector2i(43, 60), Vector2i(35, 60), Vector2i(34, 64)],
			"路都叫雪盖了。", "方才那声比雷还响。骡子缩着脖颈好半晌，才肯把头从我怀里挪开。" if broken else "平日在这条道上跑，闭着眼也认得树。今儿雪一大，连树都是一个样儿。"),
		Person.new("薛真", "担衣老农", 13, [Vector2i(41, 59), Vector2i(32, 57), Vector2i(33, 62)],
			"多穿一件。", "这是家里赶出来的几件夹袍，露着絮的地方我又缝了一道线。谁在外头守夜，谁就披上。"),
		"手还弯得过来么？", "能，替我接接担子。")
	book.pair("林外", "snow",
		Person.new("罗小娘", "采薪妇", 1, [Vector2i(32, 51), Vector2i(26, 56), Vector2i(24, 59)],
			"雪压折了枝。", "今冬不愁没柴，愁的是雪一直下。走到林子深处，连自个儿刚踩的脚印都寻不见了。"),
		Person.new("雍泰", "樵人", 0, [Vector2i(30, 53), Vector2i(27, 60), Vector2i(23, 56)],
			"当心头顶积雪。", "我原先能学两声山雀叫，迷了路便这么招呼同伴。昨儿招来的却是一林子真雀儿。"),
		"你听听，那是山雀？", "我这回还没张嘴呢。")
	if book.has("FLAG_T5_BRIDGE_READY") and not broken:
		book.alarm("sledge", "让出官道！", "别在路中间！",
			"骡子先一步听见动静，方才一个劲儿往林子里拽。", "我这两捆衣裳先藏起来，别绊着人。", true)
		book.alarm("snow", "雪里有马声！", "这边扶稳了！",
			"树上的雪都叫震下来了。先把老人往背风处领。", "这动静，叫我想起山洪来时的声响。", true)



static func _eastern_camp(book: Cast) -> void:
	var crossed := book.has("FLAG_T5_BRIDGE_BROKEN")
	var honoured := book.has("FLAG_T5_HEROIC")
	book.pair("东岸哨所", "torch",
		Person.new("任路", "东营哨卒", 16, [Vector2i(71, 34), Vector2i(73, 38), Vector2i(68, 37)],
			"一人一支火把。", "大雪里我瞪得眼睛生疼，眼看着你们一个个过来。今夜这支火把，值得。" if crossed else "隔河点灯，那头若有人走近了，能知道这边还留着人接。"),
		Person.new("晏安", "巡夜军士", 17, [Vector2i(71, 31), Vector2i(74, 30), Vector2i(70, 27)],
			"留盏背风灯。", "渡过来的弟兄说，真有人能拦下那匹快马。等天亮了，我得跟大伙儿好好说说。" if honoured and crossed else "两个人轮流巡更，一来一回，雪上的脚印倒像有一队人。"),
		"还剩多少灯油？", "够亮到鸡鸣。")
	book.pair("义营后灶", "wine",
		Person.new("丁南", "守灶人", 14, [Vector2i(77, 39), Vector2i(81, 41), Vector2i(85, 37)],
			"锅里有热汤。", "今夜什么酒都不如一碗热汤暖和。我先给你留着，回头想起来了便来。"),
		Person.new("甘余", "温酒妇", 7, [Vector2i(80, 39), Vector2i(84, 40), Vector2i(88, 36)],
			"酒盏都烫过。", "客人平安到了，先问我旁人还有热汤喝没有。我连汤带锅都给端出来了。" if crossed else "说是今晚有远客来，我把盏冲了三遍，免得风里头的雪落了灰。"),
		"还要添几双箸？", "来多少，都坐得下。")
	book.pair("东营马厩", "cloak",
		Person.new("和庸", "掌厩骑卒", 18, [Vector2i(76, 48), Vector2i(70, 49), Vector2i(72, 55)],
			"毡子给马披上。", "今夜挑了匹最稳的老马。风里头骑得再快，也得把人安安稳稳送回来。"),
		Person.new("李月", "缝毡老妇", 2, [Vector2i(78, 47), Vector2i(82, 50), Vector2i(85, 54)],
			"缺扣的送来。", "去年做得最大的一件披风，让他们拿去裹了匹马。我照那尺寸再做两件，谁都穿得了。"),
		"这身旧毡沉不沉？", "沉些好，不往上翻。")
	if book.has("FLAG_T5_COMPLETED"):
		book.quiet("wine", "再留一碗吧。", "碗底还温着。",
			"刚撤了酒案，灶上还留着一锅热汤。跑远路的，临走前总该暖暖身子。",
			"酒席散了，有人去牵马，有人伏案抄文书。我把灶边的灯也拿给他们了。")
	elif book.has("FLAG_T5_ZHANGLIAO_DOWN") and not crossed:
		book.alarm("torch", "火把举高些！", "留出空地！",
			"雪幕里什么都看不清了，只有那声马嘶听得真切。", "营前都让开了，只盼人平安过来。")
