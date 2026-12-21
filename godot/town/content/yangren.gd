extends RefCounted
## 长沙军驻阳人。宛城军中旧识随军至此，口粮和担架上的声气随玩家在酸枣、阵前的选择变化。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_tents(book)
	_line(book)


static func _tents(book: Cast) -> void:
	var grain := book.has("FLAG_T6_GRAIN_DELIVERED")
	var bond := book.has("FLAG_T3_SUNJIAN_BOND")
	book.pair("先锋营", "flags",
		Person.new("徐江", "江东掌旗", 16, [Vector2i(44, 58), Vector2i(41, 55), Vector2i(39, 60)],
			"看旗根，别看风。", "宛城时我举着将军的牙旗，亲眼看过诸位的身手。过了这些年，这杆旗都比原来短了半截，诸位倒是精神如旧。" if bond else "宛城时扛一杆旗，手上总起水泡。如今教新兵举旗，一偏半寸，我便瞧得清清楚楚。"),
		Person.new("钱南", "江东队率", 19, [Vector2i(42, 59), Vector2i(40, 52), Vector2i(38, 54)],
			"后队跟齐！", "当年我站在队尾最爱探头看热闹。如今领一队人，个个伸长脖子，才知道当年的老队率有多难。"),
		"牙旗够高么？", "旗高了，你也站直些。")
	book.pair("营西灶", "porridge",
		Person.new("羊三", "长沙军火头", 14, [Vector2i(35, 54), Vector2i(33, 60), Vector2i(30, 53)],
			"一人再添一勺！" if grain else "锅底也舀净了。", "从前在宛城煮饭，愁锅太深。如今一车粮到营，我又恨锅太浅。眼瞧着人齐了，我得赶着蒸下一锅。" if grain else "这口锅从宛城一路跟来。以前怕它深，舀不到底，这两日一低头就能看见自个儿的脸。"),
		Person.new("钟秫", "执斗卒", 0, [Vector2i(32, 56), Vector2i(28, 57), Vector2i(29, 62)],
			"把斗扶正！" if grain else "轻一点，莫撒。", "量粮量得手腕发酸。这样的酸痛，真想每日都有。" if grain else "出门时阿父送我一只量斗，教我每回都要刮平，谁也不能缺。如今真难下手。"),
		"还有后头几营么？", "都有，照着人头来。" if grain else "我再各处问问。")
	if book.has("FLAG_T6_GRAIN_RESTORED") and not grain and not book.has("FLAG_T6_SUN_MET"):
		book.quiet("porridge", "听见车响了！", "斗拿来了。",
			"辕门外响了几声，我连勺子都攥紧了。也不知这一趟送来的是不是粮食。",
			"还得等营里点收。我把斗先擦一遍，免得落进沙子。")
	book.pair("南道", "messenger",
		Person.new("吴庆", "送信骑卒", 18, [Vector2i(50, 60), Vector2i(54, 63), Vector2i(55, 60)],
			"有人托书么？", "十里外扬起一片土，我便晓得是自己人还是旁人。若是母亲托来口信，十里外我就想听清。"),
		Person.new("侯步", "营中书佐", 5, [Vector2i(52, 58), Vector2i(53, 54), Vector2i(56, 55)],
			"别把简颠散。", "弟兄们托我写信，前头各说各话，末了都是一句，儿在军中安好，勿念。"),
		"今儿捎了几封家书？", "把你那封也算上，九封。")



static func _line(book: Cast) -> void:
	var fighting := book.has("FLAG_T6_SUN_MET") and not book.has("FLAG_T6_HUAXIONG_DOWN")
	var aid := book.has("FLAG_T6_GAOSHUN_MERCY")
	book.pair("前营西", "drums",
		Person.new("马安", "督鼓校尉", 19, [Vector2i(40, 44), Vector2i(35, 45), Vector2i(38, 48)],
			"手别抖。", "我头一遭上阵，鼓声响了一夜，下来两耳嗡嗡的。如今我只管看着这些新卒的手。"),
		Person.new("程满", "执槌新卒", 16, [Vector2i(37, 42), Vector2i(34, 47), Vector2i(40, 46)],
			"还得再练两下。", "练时鼓面上放一捧粟，落槌要让粟粒跳得一样高。后来换成了砂砾。"),
		"手攥这么紧做什么？", "怕这槌子自个儿跑了。")
	book.pair("前营东", "leather",
		Person.new("龚光", "甲士", 17, [Vector2i(55, 44), Vector2i(59, 46), Vector2i(57, 48)],
			"肩带都扎好。", "这领甲换过三回皮绳，背后还缝着阿妹的旧荷包。空的，装些念想。"),
		Person.new("万宣", "缀甲人", 9, [Vector2i(58, 43), Vector2i(62, 47), Vector2i(60, 50)],
			"缺片的来找我。", "甲叶碰着响，不全是它没系紧。人也有腿打颤的时候，老卒不过比新卒藏得好。"),
		"新皮绳会不会太硬？", "你活动两下肩膀。")
	book.pair("东营伤棚", "cot",
		Person.new("潘质", "军中医官", 11, [Vector2i(62, 53), Vector2i(66, 55), Vector2i(64, 60)],
			"留些空铺。", "今儿担下来的有穿黑甲的，也有咱们的。到我跟前，都只问一句，伤在哪里。" if aid else "忙过一阵子，忽然听见隔壁伤号打起了呼噜。那一刻，竟觉得比听曲还好。"),
		Person.new("薛松", "担架领队", 16, [Vector2i(63, 50), Vector2i(67, 52), Vector2i(69, 58)],
			"跟着我脚步。", "方才抬的那位硬是不肯开口。后来我哼了句吴音，他也轻轻跟着唱了。年年旧曲，还真有用。" if aid else "早年在宛城，我们两个抬担子总爱哼支吴曲。如今一队人跟着唱，有的腔儿都跑到北边去了。"),
		"木架够不够？", "我把空车也带来了。")
	book.pair("东坡", "horse",
		Person.new("凌大", "老马夫", 10, [Vector2i(73, 53), Vector2i(78, 50), Vector2i(80, 55)],
			"叫它安闲。", "宛城那年最能撒欢的马，头上也添了白毛。如今有小马跟着跑，它却不肯做头一个了。"),
		Person.new("孙轸", "部曲骑将", 18, [Vector2i(76, 52), Vector2i(77, 57), Vector2i(72, 60)],
			"辔头一寸莫松。", "战马认得营中的鼓。听惯了，又不全信它，总要先拿鼻子来碰一碰我。"),
		"安闲还肯听你的？", "肯啊。听完转身就走。")
	if fighting:
		book.alarm("drums", "执槌候令！", "鼓绳收好！",
			"若是听不清号令，宁肯先问一声。这里许多人的性命都系在这一槌上。", "我把鼓槌缠在腕上，任它怎么晃也掉不下来。")
		book.alarm("leather", "前阵列齐！", "收起工具！",
			"从我这儿往前望，袍角都给沙尘打白了。", "阵前有人催着要甲，我得快些把手头的都补上。")
		book.alarm("cot", "把铺位腾出来！", "备担架！",
			"旁边的水缸已让人抬走了。担架从这儿转弯，再不用怕磕着脚。", "别着急，往返一趟也费不了多久。", true)
