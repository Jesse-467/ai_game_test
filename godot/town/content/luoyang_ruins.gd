extends RefCounted
## 故都余烬。街坊在南门两翼找亲人、照应伤者，石经前、太庙与西城夜话都留空。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_door(book)
	_relief(book)


static func _door(book: Cast) -> void:
	var fire := not book.has("FLAG_T6_FIRE_SAVED")
	var tent := book.has("FLAG_T6_MEDICAL_HUT")
	book.pair("永宁里旧址", "hoop",
		Person.new("皂角", "卖浆人之子", 3, [Vector2i(42, 60), Vector2i(39, 59), Vector2i(35, 62)],
			"阿婆在这儿。", "阿婆在那边坐着，刚才还喝了半碗水。我的竹圈烧断了，回头再做个新的。" if tent else "我摸到一截柳条，上头还打着我拴的结。阿婆说这地方从前就是我们的巷口。"),
		Person.new("陆阿婆", "离家的卖浆人", 2, [Vector2i(39, 61), Vector2i(36, 58), Vector2i(31, 61)],
			"孩子找着了。", "有块能坐的地方，我就安心了。要是家里磨浆的石磨还在，真想给他们磨上一锅。" if tent else "我身上只剩这只小木碗。往常拿它给人舀浆，今日拿着它，在这里等人回来。"),
		"阿婆，咱们往哪儿去？", "你牵着我，走到哪儿都行。")
	book.pair("南门东", "bell",
		Person.new("邴铜", "旧市鼓吏", 6, [Vector2i(51, 58), Vector2i(54, 60), Vector2i(59, 58)],
			"慢些，脚下烫。", "几十年了，头一回到了时辰，手里握着鼓槌，却不知该往哪里敲。"),
		Person.new("蓟三", "护送街坊的伙计", 14, [Vector2i(53, 62), Vector2i(57, 61), Vector2i(61, 59)],
			"衣角压住。", "鼓架塌的时候，我师傅还去抱那面鼓。我把人拉回来，连说了三遍，城门早开了。"),
		"人都出去了吗？", "我再去数一趟。")
	book.pair("巷尾", "keys",
		Person.new("水娘", "避乱妇人", 1, [Vector2i(26, 59), Vector2i(20, 58), Vector2i(18, 61)],
			"钥匙还在。", "有一回我从南城走，钥匙一直捏在手里。今儿回来看，铜锁都化在瓦底下了。"),
		Person.new("缪方", "迁徙乡民", 20, [Vector2i(23, 60), Vector2i(21, 62), Vector2i(16, 59)],
			"包袱放这里。", "上回还有家门能锁，这一回搬家，一根扁担两只筐，倒轻省。"),
		"能打个新锁么？", "等有了门，咱们一道去。")
	if fire:
		book.alarm("bell", "街心还有火！", "往外站些！",
			"我这嗓子还没哑。鼓没了，我还能喊。", "你走过去瞧见摔倒的人，千万拉一把。")
		if not tent:
			book.alarm("hoop", "阿婆，在这儿！", "别松手！",
				"阿婆的鞋底烧了个窟窿。让我在前面走，地上哪儿烫我先晓得。", "把孩子抱高一点，他一张嘴就咳。", true)



static func _relief(book: Cast) -> void:
	var clear := book.has("FLAG_T6_CLEARED_RUBBLE")
	var books := book.has("CLUE_T6_BOOKS")
	var fire := not book.has("FLAG_T6_FIRE_SAVED")
	book.pair("太学外街", "buckets",
		Person.new("贾斛", "汲水人", 0, [Vector2i(25, 51), Vector2i(21, 49), Vector2i(16, 50)],
			"这担抬过去吧。" if clear else "空桶先放下。", "总算能抬过担子了。我摸黑也能替旧邻灌满水缸，如今摆得下水缸的院子却没几处了。" if clear else "汲了半辈子水，这两只桶从来没这样轻过。街坊一个个捧着碗，问我还能不能接上一口。"),
		Person.new("阚五", "箍桶人", 9, [Vector2i(23, 53), Vector2i(21, 51), Vector2i(18, 47)],
			"再加一道箍。", "先前家家借我的桶，倒真还回来许多。没还的那几家，有人见过他们么？"),
		"这桶还吃得住水？", "抱紧桶底，便是了。")
	book.pair("东坊残垣", "leaves",
		Person.new("黄孚", "书肆旧主", 15, [Vector2i(65, 46), Vector2i(67, 49), Vector2i(71, 47)],
			"轻些抱，莫颠。" if books else "别踩着这几片。", "原来真能从火里捧出书来。缺了的几句，容我再想想，同窗里总有人背得出。" if books else "我那间书肆就剩半块招牌，一个书字，底下一横都没了。人还认得我，便好。"),
		Person.new("龚少", "昔日太学生", 5, [Vector2i(67, 44), Vector2i(71, 42), Vector2i(74, 46)],
			"一笔也得认。", "当年先生叫我抄百遍静字，我嫌烦。如今想起他提笔的手，觉得一百遍也少。"),
		"你记得下句么？", "先生，容我想一想。")
	book.pair("东坊南", "cot",
		Person.new("陈二娘", "照料伤者的街坊", 1, [Vector2i(74, 59), Vector2i(77, 62), Vector2i(82, 60)],
			"旧帛还有些。", "从前这一巷晒的帛，今儿一匹一匹都捐去搭棚了。看着白幡在风里晃，像回到自家门口。" if clear else "箱底那一匹白帛，原想留给小女儿做衣裳。她自己抱了出来，叫我先给街坊用。"),
		Person.new("蒯婶", "避乱老妇", 2, [Vector2i(71, 60), Vector2i(68, 58), Vector2i(65, 61)],
			"门上这串钱……", "门烧没了，地上却还摊着几枚铜钱。它们如今再不会响。"),
		"婶子，坐会儿吧。", "我替你把这头拽住。")
	if fire and not books:
		book.alarm("leaves", "灰又吹来了！", "掩住手里的书！",
			"灰里飘着些带字的碎纸，抓在手里，轻轻一碰便碎。", "案上的书还热着，我只抢下这两片。", true)
	if fire and not clear:
		book.alarm("buckets", "小心瓦掉下来！", "桶搁外头！",
			"你瞧瞧满地的焦木，抬着担子也不知往哪里落脚。", "担子过不去，大伙儿便先接着往下传。", true)
