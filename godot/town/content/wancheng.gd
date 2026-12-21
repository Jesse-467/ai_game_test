extends RefCounted
## 秋日宛城。军民止步于城南，东壕、废屋和城内的交锋留给玩家。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_rear(book)
	_camp(book)
	_front(book)


static func _rear(book: Cast) -> void:
	var toast := book.has("FLAG_T3_COMRADES_TOAST")
	book.pair("南营", "bedding",
		Person.new("伍茅", "卷席人", 0, [Vector2i(44, 59), Vector2i(41, 63), Vector2i(44, 65)],
			"一席卷两头。", "营里人见了我就问铺盖。我说铺盖管够，就是有人的脚总要露在外头。", "地凉，多垫一层。"),
		Person.new("珍娘", "缝被妇人", 1, [Vector2i(42, 57), Vector2i(36, 55), Vector2i(40, 60)],
			"把针囊递来。", "昨夜灯下缝被，一不留神把自家袖子也缝进去了。等我起身，跟前一排人全醒了。"),
		"今儿又添几床？", "八床。给你留了半床。")
	book.pair("南营", "jug",
		Person.new("安九", "掌酒卒", 16, [Vector2i(34, 55), Vector2i(30, 54), Vector2i(27, 49)],
			"桌腿歪了！" if toast else "小坛靠里。", "好家伙，掰个手腕险些把我新垫的桌腿连根拔了。输赢没看清，我光顾着扶酒坛。" if toast else "木片上全是弟兄们角力记的胜负，我倒想在背面记记谁喝了几碗。"),
		Person.new("庾丰", "烧陶匠", 9, [Vector2i(31, 52), Vector2i(27, 53), Vector2i(29, 47)],
			"空坛也值钱。", "酒坛一转手总有些磕碰。倒是送来时的那圈草绳，一根没少。"),
		"这一圈印子打哪儿来的？", "运坛子时绳勒的。")
	book.pair("辎重道", "cart",
		Person.new("苏策", "牵牛人", 10, [Vector2i(51, 59), Vector2i(50, 55), Vector2i(54, 53)],
			"这牛认乡音。", "从吴地一路赶车到南阳，牛早听惯了我的调子。旁人喊破嗓子，它只当是唱曲儿。", "走喽，阿青。"),
		Person.new("娄安", "辎车卒", 14, [Vector2i(52, 62), Vector2i(59, 61), Vector2i(59, 56)],
			"车轴别沾沙。", "不管哪一营，只要有人喊一声搭把手，总能从泥里把车推出去。"),
		"牛怎么又不走了？", "你把脚从绳上挪开。")



static func _camp(book: Cast) -> void:
	var bond := book.has("FLAG_T3_SUNJIAN_BOND")
	var won := book.has("FLAG_T3_WANCHENG_WON")
	book.pair("行辕东", "ranks",
		Person.new("钱南", "江东刀手", 17, [Vector2i(67, 48), Vector2i(71, 51), Vector2i(69, 54)],
			"好一场较量！" if bond else "帻带系紧。", "昨日看将军与好汉较量，我跟着比了半宿。今儿提水，胳膊愣是抬不动。" if bond else "将军一笑，隔着三重营帐也听得见。营里谁跟着笑得最响，谁就先被点去操练。"),
		Person.new("徐江", "牙旗手", 16, [Vector2i(69, 46), Vector2i(72, 44), Vector2i(74, 49)],
			"风转了。", "我家在江边，从小跟船看风。如今举着牙旗，也得看风使力。", "旗脚抬高！"),
		"瞧见我挥旗么？", "瞧见了，半张脸都是。")
	book.pair("行辕西", "medic",
		Person.new("潘质", "军医", 11, [Vector2i(55, 47), Vector2i(52, 50), Vector2i(56, 52)],
			"留条过道。", "行军时最不好找的就是一块干净平地。今儿帐外晒得暖，我让伤员都出来坐了坐。", "担架轻放。"),
		Person.new("薛松", "抬担军士", 16, [Vector2i(55, 44), Vector2i(50, 46), Vector2i(53, 51)],
			"搭一把手。", "抬担子得合拍。我们一左一右哼着吴曲，听得连担上那位也开了腔。"),
		"木架扎紧了么？", "您摇摇看。")
	book.pair("营东厩", "mane",
		Person.new("孙轸", "骑卒", 18, [Vector2i(78, 51), Vector2i(82, 47), Vector2i(84, 52)],
			"把马鬃理顺。", "这小马出生那年我刚入伍。如今它比我多一道伤疤，官阶倒和我一样。", "鞍桥还牢。"),
		Person.new("凌大", "养马人", 10, [Vector2i(77, 54), Vector2i(80, 56), Vector2i(86, 55)],
			"晒草晒草。", "我给马取名一向照着性子。最能撒欢的那匹叫安闲，盼它学学这两个字。"),
		"安闲今儿如何？", "绳结又被它咬开了。")
	book.pair("南营东灶", "rice",
		Person.new("杜藕", "运米妇", 7, [Vector2i(65, 53), Vector2i(68, 59), Vector2i(69, 62)],
			"南米，北粟。", "南人想吃饭，北人想吃饼，倒都惦记着同一篮咸菜。", "米袋收好。"),
		Person.new("羊三", "灶下小卒", 14, [Vector2i(62, 54), Vector2i(60, 51), Vector2i(62, 61)],
			"今日谁添柴？", "我干活最怕那口深锅，身子一歪，半个人都要栽进去。"),
		"蒸饭还是做饼？", "都做。给我留锅巴。")
	if book.has("FLAG_T3_SUN_MET") and not won:
		book.alarm("medic", "担架备下！", "空些地方！",
			"前营要动了，先顾着新送下来的伤者。", "今儿不唱曲，留着气力赶路。", true)
		book.alarm("ranks", "听将军号令！", "举旗！",
			"隔着营帐听见刀环碰响，便知道弟兄们都准备好了。", "风在往城里刮，旗子张开正好。")
	elif won:
		book.quiet("medic", "慢点坐起来。", "我去取热水。",
			"鼓声一歇，那些硬撑着说没事的才肯坐下。", "回来了。这趟担子轻，扶着他走回来就是。")



static func _front(book: Cast) -> void:
	var won := book.has("FLAG_T3_WANCHENG_WON")
	book.pair("濠南", "shield",
		Person.new("应崇", "盾手", 17, [Vector2i(43, 44), Vector2i(46, 48), Vector2i(46, 53)],
			"盾沿别磕地。", "街那头已经有人收拾瓦砾了。我这面盾，给他们当半日簸箕。" if won else "我这盾挡过箭也挡过雨。昨儿弟兄们借它打水，才知道有个洞。"),
		Person.new("左衡", "修盾匠", 9, [Vector2i(40, 45), Vector2i(36, 47), Vector2i(42, 48)],
			"皮面绷直。", "看这盾背面刻的一个个字，都是用过它的人的乡里。刻到第八个，绕回南阳了。"),
		"我那块补好没有？", "给你补了两层。")
	book.pair("西桥外", "rafts",
		Person.new("戴回", "水手", 8, [Vector2i(25, 45), Vector2i(23, 49), Vector2i(18, 47)],
			"岸边泥深。", "旧日我在江上载人，过了江还常往回望。到了这儿，等我过河的是满城的人。"),
		Person.new("殷山", "取水卒", 16, [Vector2i(21, 45), Vector2i(19, 51), Vector2i(15, 46)],
			"满桶先行！", "夜里井绳一响便有人醒，索性大伙儿一块儿担。两趟下来，各帐的桶全满了。"),
		"肩膀磨疼了？", "没，桶底漏了。")
	book.pair("西营", "hemp",
		Person.new("耿母", "纺麻老妇", 2, [Vector2i(24, 55), Vector2i(20, 58), Vector2i(17, 53)],
			"捻成一股。", "终于有人下来问我借扫帚了。院里的灰，扫扫就能住。" if won else "城里那间小屋还留着我一架旧机杼。手闲不住，出来也只好捻线。"),
		Person.new("陈五", "南阳乡勇", 0, [Vector2i(21, 56), Vector2i(16, 56), Vector2i(13, 51)],
			"我去添点柴。", "阿母每天往城头望上好几遍，问她瞧见什么，只说今日的云好。"),
		"门前那棵枣树呢？", "高着呢，城外都瞧得见。")
	if book.has("FLAG_T3_SUN_MET") and not won:
		book.alarm("shield", "听鼓，上盾！", "当心头上！",
			"前队起身，后队抬盾。还没轮到咱们，也得把绑带都系紧。", "修好的都搁右手边了。你过营道，脚下别绊着。")
		book.alarm("rafts", "靠岸的人回来！", "桶先撂下！",
			"北岸有动静，河上这阵子容不得船。", "我得先把人带回去，水洒了就洒了。", true)
