extends RefCounted
## 酸枣大营。南帐丝竹、西营候粮与北岸军旗各有日程，谁也不替玩家指出查账的门道。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_south(book)
	_grain(book)
	_east(book)


static func _south(book: Cast) -> void:
	var returned := book.has("FLAG_T6_CAO_RETURNED")
	book.pair("南门", "flags",
		Person.new("戴远", "引路小卒", 16, [Vector2i(45, 57), Vector2i(41, 53), Vector2i(41, 58)],
			"认清军旗！", "从进辕门到找到自家帐，我头一趟逛遍了人家的炊灶。都是一样的锅，就是口音不同。", "又是哪一营的？"),
		Person.new("杜通", "传令骑", 18, [Vector2i(48, 57), Vector2i(52, 55), Vector2i(50, 58)],
			"鞍都磨亮了。", "才从汴水那边回来的一拨人，衣上还沾着泥。到了盟帐口，连一盏热水也没等到。" if returned else "一面牙旗一位主将。若把递过的口信绣在旗上，怕是早把旗面盖满了。"),
		"认得我是哪一营的？", "认得你，不认得你的旗。")
	book.pair("西南帐", "flute",
		Person.new("虞莫", "吹笙人", 5, [Vector2i(35, 51), Vector2i(31, 53), Vector2i(28, 49)],
			"曲子又换了。", "昨日这支曲子吹到一半，帐里说不合乡音。今日换了一支，帐里又坐了旁人。", "容我换口气。"),
		Person.new("韩阿翁", "老鼓手", 15, [Vector2i(32, 49), Vector2i(26, 47), Vector2i(29, 51)],
			"到哪一段了？", "少年时听鼓就想上马。如今鼓槌在我手里，敲到夜里，只想找个枕头。"),
		"那句再来一遍？", "你先让笙歇一歇吧。")
	book.pair("南行辕", "pack",
		Person.new("陶百", "理鞍人", 10, [Vector2i(58, 56), Vector2i(55, 53), Vector2i(51, 51)],
			"鞍毯垫整齐。", "第一拨马换了三回鞍，都没走出营门。倒是送信的人来得勤，马鞍一沾背就走了。"),
		Person.new("吴季", "候命弓手", 17, [Vector2i(59, 58), Vector2i(63, 57), Vector2i(67, 59)],
			"矢箙别离身。", "在家练射，母亲总在箭旁缠一缕青线，说是掉在草里好找。到了营里，也没舍得解。"),
		"听见喊咱们了么？", "喊的是添酒。")
	book.pair("南帐东", "serve",
		Person.new("姚秀", "执盏人", 14, [Vector2i(62, 47), Vector2i(65, 49), Vector2i(69, 46)],
			"左席还少两盏。", "各家酒盏都有花纹。起先我还记谁坐哪一席，后来只记这桌雁，那桌鹿。"),
		Person.new("鲁梅", "厨下妇人", 7, [Vector2i(65, 47), Vector2i(70, 49), Vector2i(74, 50)],
			"炙肉趁热。", "那位浑身是泥的客人掀帘出去，席间好歹静了片刻。转眼又有人嚷着添菜。" if returned else "灶上烧得人睁不开眼，席间倒有人嫌酒太凉。我若过去坐坐，怕也会这么说。"),
		"今夜何时收席？", "先把早炊的米淘了吧。")
	if returned and not book.has("FLAG_T6_ALLIANCE_DONE"):
		book.alarm("pack", "鞍具都备齐了！", "束好行装！",
			"这几匹许久没撒开腿儿跑了。这边才提缰，那边已经踩起蹄子来了。", "听说有人要去前营。我这箭囊倒是早备齐了。")



static func _grain(book: Cast) -> void:
	var grain := book.has("FLAG_T6_GRAIN_RESTORED")
	book.pair("西营外", "baskets",
		Person.new("季姥", "提篮老妇", 2, [Vector2i(19, 36), Vector2i(17, 39), Vector2i(12, 38)],
			"有人来推车了。" if grain else "这篮子轻得很。", "见他们把粮车推走，才晓得前阵也有人饿着。我的儿也在那里，今日总能吃上一顿。" if grain else "路边坐久了，能听出空车和满车的响动。可我想听的，是自家锅里冒的那几声响。"),
		Person.new("小榛", "拾穗女童", 4, [Vector2i(16, 35), Vector2i(14, 40), Vector2i(10, 35)],
			"阿婆，给你。", "我捡了颗最大的枣给阿婆，她咬一小口又递了回来。我们吃了好久，也没吃到核。"),
		"你手里还藏了什么？", "枣核，回去种。")
	book.pair("西营南", "wheel",
		Person.new("姜渠", "车轮匠", 9, [Vector2i(29, 35), Vector2i(33, 35), Vector2i(35, 40)],
			"车辙新压出来的。" if grain else "别让车轮陷了。", "头车一动，后头的便也跟着动。许久没听见这么齐整的辙声了。" if grain else "我补的是车轮，车往哪儿去，倒从没人问过我。可惜了上好的榆木，搁久了怕潮。"),
		Person.new("郝慎", "挽牛夫", 10, [Vector2i(31, 38), Vector2i(29, 41), Vector2i(24, 39)],
			"牛要歇肩。", "我这老牛脾气犟，非得让它先挑个舒坦地方站好，我才能往肩上搭轭。"),
		"它怎么又停了？", "等你把锤子挪开。")
	book.pair("列营西", "porridge",
		Person.new("许勉", "流寓乡民", 20, [Vector2i(20, 48), Vector2i(16, 51), Vector2i(13, 47)],
			"借半个陶钵。", "我有只好钵，渡河时让人拿去舀船里的水了。船上的人都到了岸，这笔买卖划算。"),
		Person.new("卫苇", "缝补人", 1, [Vector2i(22, 50), Vector2i(25, 48), Vector2i(27, 52)],
			"还剩两针。", "我把两只袋子拆了拼成一床被，白日收起来，夜里能盖三个小的。"),
		"这匹布够长么？", "你捏住，我再抻一抻。")



static func _east(book: Cast) -> void:
	var sent := book.has("FLAG_T6_ALLIANCE_DONE")
	book.pair("东营", "jar",
		Person.new("袁迟", "汲水卒", 0, [Vector2i(78, 47), Vector2i(82, 49), Vector2i(86, 48)],
			"让一让，水满！", "我给三处营帐送水，一处要热的，一处要凉的。剩下一处呢，压根儿不记得叫过水。"),
		Person.new("冯子", "烧水人", 14, [Vector2i(80, 50), Vector2i(76, 53), Vector2i(73, 51)],
			"水沸了。", "听他们念家信，才知道都有口老井惦记着。明明家家都有水，偏爱喝自家的。"),
		"这缸是谁家的？", "不管谁家，先舀一瓢。")
	book.pair("东辕道", "matches",
		Person.new("扬缙", "持幡卒", 16, [Vector2i(67, 39), Vector2i(64, 35), Vector2i(60, 42)],
			"旗杆靠左！", "同姓的人都挤在一处，点卯一喊，七八个人一齐应声。我索性在幡角绣了条小鱼。"),
		Person.new("石朗", "巡营校尉", 19, [Vector2i(70, 38), Vector2i(76, 35), Vector2i(78, 41)],
			"帐距要留足。", "这一营拔了几匹马往南走，留下的地方又有人来扎帐了。" if sent else "前后两营的旗绳叫风缠到了一处。各家只认得自家的绳头，解到如今还没解开。"),
		"幡杆直了么？", "你站直了再问。")
	book.pair("东北营", "saddles",
		Person.new("翟生", "乘马卒", 18, [Vector2i(74, 29), Vector2i(77, 24), Vector2i(82, 29)],
			"给马刷刷背。", "营里马多，我给它取了个人名。昨儿一喊，隔壁帐里有个兄弟也应了一声。"),
		Person.new("廉持", "厩吏", 10, [Vector2i(71, 31), Vector2i(66, 30), Vector2i(68, 24)],
			"拴紧绳头。", "这群马里头，最胆小的那匹能一夜叫醒十几匹。打雷之前，我先去陪它。"),
		"它今夜又叫么？", "你别在它耳边说话。")
	book.pair("东北营", "stitch",
		Person.new("藕娘", "裁旗人", 7, [Vector2i(58, 22), Vector2i(61, 17), Vector2i(58, 13)],
			"换一捆红线。", "成日埋头缝彩旗，抬眼再看自家袖口，好些布头都缝在上头了。"),
		Person.new("冉稚", "录事", 5, [Vector2i(62, 23), Vector2i(65, 20), Vector2i(68, 16)],
			"军中名册在此。", "问我营里有多少帐，我答得出。若问里头是什么人，得先等他们把各自的名册交齐了。"),
		"绣哪个字？", "少一画的那个，省线。")
