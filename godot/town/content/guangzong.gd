extends RefCounted
## 广宗。粮仓、工坊、帅帐与流民的闲谈跟随本地事件变化。
## 对白不假定赵云、墨衡必定同行，也不提前决定周仓的去向。

const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_headquarters(book)
	_stores(book)
	_workshops(book)
	_north(book)
	_south(book)
	if book.has("FLAG_T1_GRANARY_FIRE") and not book.has("FLAG_T1_MOHENG_JOINED"):
		_fire(book)
	elif book.has("FLAG_T1_NIGHT_ALERT") and not _victory(book):
		_night(book)


static func _victory(book: Cast) -> bool:
	return book.has("FLAG_T1_BOSS_WON") or book.has("FLAG_T1_ZHANGLIANG_DEFEATED")


static func _fire(book: Cast) -> void:
	book.alarm("dispatch", "三号仓起火了！", "去西仓，快！",
		"是西边，三号粮仓！", "先去西仓，卢公这里我来照看。")
	book.alarm("granary", "烟都飘到这儿了！", "别挤，留条道！",
		"他们说是墨先生放的火，可有人看见了么？", "这是乡亲们一袋一袋运来的粮啊！")
	book.alarm("scales", "账册先拿出来！", "伙夫老孙呢？",
		"这里头记着各部的口粮，我得看好它。", "老孙一听铜锣就往灶后头钻，像是吓坏了。")
	book.alarm("supper", "三号仓，快去！", "谁去叫军医？",
		"营里的弟兄们都奔西仓去了。", "当心脚下，别绊着人。")
	book.alarm("kitchen", "老孙，听得见么？", "让开！让开！",
		"刚才还在帮我择菜，转眼就不见了。", "烟太大，什么也看不清。")
	book.alarm("tools", "墨先生被围了！", "我们也去西仓！",
		"墨先生是个粗嗓门，可平时谁有难处，他第一个肯帮忙。", "快去西仓看看，别叫他们冤了好人！")


static func _night(book: Cast) -> void:
	book.alarm("dispatch", "东营告急！", "快向将军禀告！",
		"东边的号角从方才响个不停。", "此地有我在，少侠快去东营吧！")
	book.alarm("banners", "好重的雾！", "北军旗还在！",
		"在这儿只瞧见一片雾，连东哨的灯也看不清。", "我得看好这面旗，别让风卷走了！")
	book.alarm("messenger", "东边起雾了！", "号角又响了！",
		"驿马都惊了，军士们还在忙着安抚。", "我家兄长就在东营，但愿他平安回来。")
	book.alarm("sentry", "乡亲们，快回营！", "那雾来得蹊跷。",
		"方才还瞧得见星光，这会儿连自己的手都看不清。", "只盼这场大雾早些散去。")
	book.alarm("herbs", "再取些干净布来。", "这边还缺人手！",
		"从东营过来的病号挤满了棚子。", "大家都在帮忙，伤者一个也不能落下。")


static func _headquarters(book: Cast) -> void:
	var warned := book.has("FLAG_T1_LUZHI_WARNING")
	var clear := _victory(book)
	book.pair("帅帐西阶", "dispatch",
		Person.new("尹燧", "传令卒", 16, [Vector2i(43, 32), Vector2i(41, 31), Vector2i(39, 33)],
			"有捷报！" if clear else "将军还未歇息。",
			"方才报捷，卢将军头一句问的是，营外乡亲可都还好。听见平安二字，他才肯坐下。" if clear else "北中郎将卢植就在前头帅帐里。来报乡里疾苦的，老将军再忙也肯听。"),
		Person.new("文叔", "帅帐书佐", 5, [Vector2i(43, 38), Vector2i(46, 40)],
			"笔墨取来了。",
			"你们说的左丰一事，将军已记下了。照他的性子，宁肯自个儿蒙屈，也不会动乡亲们的一分粮。" if warned else "我自幼读卢先生的文章，做梦也没想到，有朝一日能在军帐里替先生誊写书牍。"),
		"先生又忘了用饭？", "温着呢，我去催。")
	book.pair("帅帐东阶", "banners",
		Person.new("周朴", "掌旗卫士", 17, [Vector2i(51, 32), Vector2i(53, 32), Vector2i(51, 30)],
			"风又起了。", "这面旗随将军走了许多地方，边角缝了又缝。看见它在，心里就稳当。"),
		Person.new("姚缝", "补衣匠", 9, [Vector2i(54, 36), Vector2i(56, 38)],
			"把破处拿来看看。", "我在乡里专给孩子们缝虎头鞋，到了营里，连这么大的帅旗也要我来补。"),
		"这一角能补好么？", "你先把手松开。")
	book.pair("帐后长街", "courier",
		Person.new("章追", "驿骑", 18, [Vector2i(44, 24), Vector2i(40, 23), Vector2i(44, 27)],
			"洛阳来的文书。", "西来的驿骑只肯换马，不肯留下喝碗水。我也盼着有封从家里来的信。"),
		Person.new("苏慎", "文书吏", 5, [Vector2i(47, 24), Vector2i(48, 21)],
			"让我看清封泥。",
			"有个自称小黄门亲信的，来回打听这边的账目。你们早些提醒将军，真是再好不过。" if warned else "来人嘴上说得再好听，我也得把姓名来处一一写明。得罪人总好过误了正事。"),
		"这封可要回书？", "等先生看过再说。")
	book.pair("帅帐前街", "drum",
		Person.new("鲍节", "鼓吏", 16, [Vector2i(48, 42), Vector2i(46, 45), Vector2i(51, 43)],
			"能听见鸟叫了。" if clear else "耳朵里还嗡嗡响。",
			"昨夜歇下时，我忽然听见帐外一声鸟叫。原来这儿也有春天。" if clear else "我爹在乡里给人办喜事，也打鼓。总有一天，我要再回去跟他搭把手。"),
		Person.new("曲良", "军中吹手", 14, [Vector2i(51, 41), Vector2i(54, 43)],
			"会唱乡曲么？", "营里有十几个郡的人。我只要多学一支乡曲，就能多叫几个人听见故乡。"),
		"唱个涿郡的调儿？", "你先起个头。")
	book.pair("西辕门", "supper",
		Person.new("鲁高", "守门步卒", 16, [Vector2i(34, 36), Vector2i(34, 32), Vector2i(32, 34)],
			"远来辛苦。", "从常山来的么？我兄长就在真定种田。若能替我带句话，只说我还吃得下两碗饭。"),
		Person.new("冀平", "归营骑卒", 18, [Vector2i(33, 40), Vector2i(36, 43)],
			"先吃饭再说。", "远远看见营里升起炊烟，我的马先精神起来了。说来也怪，它爱闻粟米香。"),
		"还赶得上热饭么？", "你那份我留着呢。")


static func _stores(book: Cast) -> void:
	var saved := book.has("FLAG_T1_MOHENG_JOINED")
	# 西仓南街、灶间各守木桩内侧。工役不经过后栅蜡丸，车匠留在桩外。
	book.pair("西粮仓", "granary",
		Person.new("戴谷", "守仓老卒", 19, [Vector2i(20, 31), Vector2i(21, 34), Vector2i(21, 37)],
			"这批粮保住了！" if saved else "墨先生还没歇。",
			"墨先生临走还替我把旧木匣修好了。那人嘴上说着麻烦，手却一刻也没闲过。" if saved else "墨家那位年轻人还在仓前忙活，连口水都顾不得喝。要是有人能帮他就好了。"),
		Person.new("田厚", "运粟民夫", 0, [Vector2i(23, 36), Vector2i(26, 36)],
			"肩头总算轻了。" if saved else "都让一让！",
			"一袋米从田里到这里，要过多少人的肩。如今安安稳稳进了仓，我这一路的汗就没白流。" if saved else "这批粮半路上受过一场春雨，我们晒了足足两日，才把车又赶起来。"),
		"仓里还好么？" if saved else "见墨先生了么？",
		"都好，多亏少侠。" if saved else "刚往那边去了！")
	book.pair("西仓南街", "scales",
		Person.new("方准", "司量小吏", 5, [Vector2i(29, 36), Vector2i(31, 38)],
			"斗斛都对得上。", "领粮的人总怕少，我便当着他的面量。一个人吃多少我不知道，但见不得谁白饿一顿。"),
		Person.new("余实", "伙房帮工", 14, [Vector2i(28, 38), Vector2i(25, 38), Vector2i(23, 38)],
			"今日添些葵菜。", "伙房里来了位常山的大娘。她一掌勺，连最挑嘴的老卒也多添了一勺。"),
		"伙房还缺什么？", "缺个替我洗碗的！")
	book.pair("西营灶间", "kitchen",
		Person.new("任嫂", "庖厨", 7, [Vector2i(17, 36), Vector2i(14, 37)],
			"粥开喽！" if saved else "锅底还剩几勺。",
			"今日敢把粥熬得稠些啦！南边来的几户人家也分到一碗。" if saved else "我怕粮仓出事，不敢把米一气儿都下锅。来帮忙的孩子，眼巴巴地望着呢。"),
		Person.new("伍元", "汲水人", 0, [Vector2i(19, 36), Vector2i(19, 38), Vector2i(16, 38)],
			"让条道，满桶水。", "营里最香的时候，是大清早灶火刚点起来。那股烟味，一闻便想家。"),
		"又偷吃了一口？", "替你尝尝咸淡！")
	book.pair("西营车场", "cart",
		Person.new("韩辙", "车匠", 9, [Vector2i(9, 35), Vector2i(11, 31), Vector2i(10, 33)],
			"那辆车是谁家的？", "人家托我修的是辆旧牛车。车板上有好些刻痕，原来是一路上给孩子量的身高。"),
		Person.new("郭迁", "驭夫", 10, [Vector2i(9, 38), Vector2i(7, 41)],
			"总算到地方了。", "小儿子说，等他的头高过车帮，就能陪我赶车了。我倒盼他能在家好好念书。"),
		"车板也换么？", "那几道刻痕得留。")
	book.pair("仓北草棚", "fodder",
		Person.new("谭庚", "草料吏", 6, [Vector2i(27, 24), Vector2i(29, 24)],
			"旧草新草分开。", "我刚来时连驴和骡子都分不清，如今单听一声响鼻，也知道是哪一匹在催我。"),
		Person.new("丁大有", "运草老农", 13, [Vector2i(31, 23), Vector2i(30, 21), Vector2i(33, 23)],
			"新草还带露水。", "头茬嫩草，给家里那匹跛脚老马也留了一小束。它跟我最久，我可不能忘了它。"),
		"背篓里怎么还剩些？", "那是给老伙计的。")


static func _workshops(book: Cast) -> void:
	var saved := book.has("FLAG_T1_MOHENG_JOINED")
	var clear := _victory(book)
	book.pair("军需工坊", "tools",
		Person.new("周尺", "军需木工", 9, [Vector2i(61, 36), Vector2i(57, 34), Vector2i(59, 38)],
			"谁把曲尺借走了？", "墨衡肯同你们远行，是真把你们当自家人了。劳烦看着他些，别又一宿不睡。" if saved else "来找墨衡？那位墨家匠人在西仓旁的工坊里。记得先打个招呼，他脾气急。"),
		Person.new("桓耳", "工坊学徒", 14, [Vector2i(64, 36), Vector2i(65, 33)],
			"又少一枚木楔。", "师父说木头也有脾气。我琢磨了三日，木头的脾气没弄明白，他老人家的倒是弄明白了。"),
		"曲尺在你那儿？", "师父，您夹在腋下。")
	book.pair("军需外帐", "ledger",
		Person.new("贺礼", "发放吏", 6, [Vector2i(65, 30), Vector2i(66, 27)],
			"账册收好了。", "前头军需官那儿有些好货。先看看行囊里已经有什么，省得多花银钱。"),
		Person.new("韩履", "军中商人", 12, [Vector2i(68, 31), Vector2i(71, 34), Vector2i(68, 34)],
			"好履不磨脚。", "军需官要我带一批大小不一的草履。我原以为全是给士卒的，没想到还有孩子的尺寸。"),
		"最小那双给谁？", "南边那个小姑娘。")
	book.pair("东营长街", "messenger",
		Person.new("傅钟", "营中骑卒", 18, [Vector2i(74, 36), Vector2i(77, 33), Vector2i(73, 32)],
			"东边安静了。" if clear else "外头乌云压顶。", "方才回营，见小贩又在路边摆起了摊。能做一日买卖，对于他们也是好消息。" if clear else "乌云在广宗城上压了好一阵。马不肯往前走，我下了马，和它并肩走回来。"),
		Person.new("邓朴", "东营卫士", 17, [Vector2i(77, 36), Vector2i(78, 40)],
			"歇一歇再走。", "东边的路尽头能望见广宗。每回抬头看那城，我都想起自己家乡的城门。"),
		"东头还有雷声么？", "只剩风声了。" if clear else "方才又响了一阵。")
	book.pair("东哨", "sentry",
		Person.new("康仲", "值更老卒", 19, [Vector2i(86, 36), Vector2i(90, 36), Vector2i(85, 33)],
			"好一个清早。" if clear else "天色说变就变。",
			"张梁退了，营里总算有空把连日积下的家书送出去。你们救下的，远不止一处营帐。" if clear else "东风一吹，远处就传来阵阵歌声。我年轻时也唱过那首歌，是我们乡里哄孩子睡的。"),
		Person.new("罗初", "新募步卒", 16, [Vector2i(86, 39), Vector2i(87, 42)],
			"老伯，讲个故事吧。", "第一回离家这么远，夜里听见有人说家乡话，我便顺着声音跟那人聊了半宿。"),
		"你家乡哪儿的？", "涿郡，靠南门那头。")
	book.pair("军医帐", "herbs",
		Person.new("何素", "随营医女", 11, [Vector2i(66, 23), Vector2i(62, 24)],
			"水可烧好了？", "营里方言太多，问人哪里疼，常常听不明白。伸出手来，人家就知道是来帮忙的。"),
		Person.new("商齐", "医帐帮工", 14, [Vector2i(69, 24), Vector2i(71, 21), Vector2i(73, 24)],
			"洗净的布在这。", "方才一个伤员让我给他读家书。念到一半他睡着了，我还是轻声把它念完了。"),
		"小郎睡沉了么？", "睡着了，正说梦话。")


static func _north(book: Cast) -> void:
	var clear := _victory(book)
	book.pair("东校场", "veterans",
		Person.new("孙勉", "北军老校尉", 19, [Vector2i(60, 15), Vector2i(57, 12), Vector2i(61, 10)],
			"肩背放松些。", "我手下最年轻的那个，来报到时鞋还穿反了。如今旁人有了难处，他总是头一个过去。"),
		Person.new("申七", "校场步卒", 16, [Vector2i(63, 15), Vector2i(66, 12)],
			"这回没穿反！", "校尉老拿我第一日穿反鞋的事打趣。可我知道，那晚帮我把鞋补好的也是他。"),
		"鞋可合脚了？", "合脚，谢校尉！")
	book.pair("东校场东侧", "oath",
		Person.new("柏仲", "甲士", 17, [Vector2i(67, 12), Vector2i(71, 12), Vector2i(67, 8)],
			"听见欢声啦！" if clear else "这儿风小些。",
			"乡亲送来一篮新蒸的饼，说是谢礼。你们才是功臣，怎么连口热饼也没吃上？" if clear else "说起家乡，北军里谁也不肯服谁。人人都说，自家的田边长着天下最高的一棵树。"),
		Person.new("伏启", "同乡甲士", 17, [Vector2i(67, 15), Vector2i(70, 17)],
			"还记得那棵槐树？", "同乡这人什么都好，就是夸起我们村那棵槐树来，总要比实在的多说几丈。"),
		"树梢能碰到云！", "你又多说两丈。")
	book.pair("西北营帐", "laundry",
		Person.new("梅婆", "补衣老妇", 2, [Vector2i(26, 13), Vector2i(22, 12)],
			"破了就拿来。", "一件衣裳经我手补了九回，穿它的人倒舍不得换新的。他说，这些针脚像他娘缝的。"),
		Person.new("孔石", "西营步卒", 16, [Vector2i(29, 13), Vector2i(28, 17), Vector2i(31, 12)],
			"这回只破个小口。", "梅婆的针脚可细了。我们替她挑水，她替我们补衣，谁也不提钱。"),
		"又把袖口扯破了？", "您怎么一眼就瞧见？")
	book.pair("西北草坡", "kites",
		Person.new("夏青", "看马少年", 10, [Vector2i(9, 13), Vector2i(13, 12), Vector2i(9, 18)],
			"别叫它跑远啦。", "那些马在营里规规矩矩，一见草地，就都像刚学会跑的小马驹。"),
		Person.new("徐昂", "巡营骑卒", 18, [Vector2i(12, 15), Vector2i(16, 17)],
			"它闻见青草味了。", "营北这片青草，是我和它都喜欢的地方。若能在这里睡一觉，做的梦一定很长。"),
		"你说它认得我么？", "你一来它就抬头。")
	book.pair("北部帐区", "books",
		Person.new("崔望", "卢门学生", 5, [Vector2i(39, 12), Vector2i(40, 10), Vector2i(44, 13)],
			"再读一遍吧。", "先生讲学时说，要把书上读到的百姓二字看成一个个人。到这儿，我才有些明白。"),
		Person.new("杜厚", "帐前随员", 14, [Vector2i(42, 13), Vector2i(46, 12)],
			"这个字我识得。", "从前递文书，只识得封上那几个字。现在先生的学生肯教我，我也能念两句了。"),
		"今日学会了什么？", "一个归字。")


static func _south(book: Cast) -> void:
	var mercy := book.has("FLAG_T0_SPARED_PEASANT")
	var trust := book.has("FLAG_T1_ZHOUCANG_TRUST")
	var met := trust or book.has("FLAG_T1_ZHOU_RESCUED_CIVILIANS")
	var visitor := "有个壮汉给大家送了些粮，饭也没吃一口便走了。我还想问问他姓什么呢。"
	if trust:
		visitor = "周仓这小子，说是交了个好朋友。笑得连碗都端不稳，白白洒了半勺粥。"
	elif met:
		visitor = "周仓给大家送了些粮，却不肯留下吃饭。见到他，你替我叫他回来可好？"
	var clear := _victory(book)
	var clinic := book.has("FLAG_T1_FREE_CLINIC")
	book.pair("南营伤兵棚", "clinic",
		Person.new("谷成", "养伤步卒", 16, [Vector2i(44, 58), Vector2i(46, 61), Vector2i(45, 57)],
			"多谢苏姑娘！" if clinic else "药棚前怎么了？",
			"苏姑娘帮弟兄们换了药，还挨个儿问起家在何处。上回有人这般问我，已经是出门前的事了。" if clinic else "我最怕听见药棚里有人半夜喊娘。能帮他们做些什么就好了。"),
		Person.new("赵素", "南营照料人", 11, [Vector2i(47, 58), Vector2i(50, 60)],
			"药炉还有余温。" if clinic else "请在棚下稍歇。",
			"你们从常山带来的药草，帮了我们好大的忙。今夜大伙儿总算能睡上一觉。" if clinic else "军医助手就在北边几步。过路的若想备些药物，可去他那儿问问。"),
		"昨夜可歇过？", "托你们的福，歇了。" if clinic else "又忙了一宿。")
	# 松树以南、第二排营帐以北是横向空道。停在林前，避免绕进周仓与树影之间。
	book.pair("南营流民棚", "shelter",
		Person.new("王家嫂", "冀州乡人", 1, [Vector2i(64, 60), Vector2i(62, 61)],
			"二牛报平安了。" if mercy else "可见过王二牛？",
			"二牛说，有位年轻游侠在涿郡放他回家。我总想当面道声谢，今日竟真能见着你。" if mercy else "王二牛去岁过了涿郡就断了音信。乡里人说，见他那时裹着黄巾，可他哪里想过打仗。"),
		Person.new("周阿福", "避乱乡民", 20, [Vector2i(62, 59), Vector2i(60, 59)],
			"慢慢说，我听着。", "周大哥常到这边来，替我们找人寻亲。别看他嗓门大，小娃娃都爱让他抱。" if met else "棚里有人捡着一只小布鞋。来问的娃娃不少，我挨个儿瞧，没一个合脚的。"),
		"二牛有消息了？", "他老娘见着他了！" if mercy else "托了人再打听。")
	book.pair("南营施粥处", "porridge",
		Person.new("申媪", "施粥老妇", 2, [Vector2i(69, 60), Vector2i(67, 60)],
			"排好，人人有。", visitor),
		Person.new("小谷", "流民幼子", 3, [Vector2i(72, 60), Vector2i(74, 58)],
			"这碗是给娘的。", "我把粥里的豆子都挑出来给娘。娘看见了，又一颗一颗塞回我碗里。"),
		"再给你添一勺？", "婆婆，您也吃呀。")
	book.pair("南营井边", "homesick",
		Person.new("柳青", "广宗织女", 1, [Vector2i(65, 48), Vector2i(62, 47), Vector2i(66, 51)],
			"听，安静了。" if clear else "城里可有消息？",
			"听说昨夜之后，路上终于能走动了。我和女儿约好，回去先看院里的那株桑。" if clear else "城里有条窄巷，巷底是我家的小院。也不知那架织机，是不是已经蒙了灰。"),
		Person.new("阿梨", "织女之女", 4, [Vector2i(68, 48), Vector2i(70, 46)],
			"娘，我还记得路。", "过石桥，拐两个弯，就是我家。娘每天都考我一回。我一回都没说错。"),
		"进门先看什么？", "先看咱家的桑树。")
	book.pair("马场", "mares",
		Person.new("赵原", "马场掌事", 10, [Vector2i(23, 55), Vector2i(26, 52), Vector2i(21, 51)],
			"喝够了就走吧。", "从真定来的小马，见到水车就不肯走。有人说马不识乡愁，我看未必。"),
		Person.new("谷雨", "照料马匹的乡人", 0, [Vector2i(26, 55), Vector2i(28, 59)],
			"枣红，认得我么？", "我儿子给每匹马都取了名字。今日来替他照料这些老朋友，得先背一遍。"),
		"那匹白的叫什么？", "叫乌云。别问我。")
	book.pair("马场南道", "pilgrims",
		Person.new("庞老", "避乱老农", 13, [Vector2i(37, 60), Vector2i(33, 59), Vector2i(39, 63)],
			"这几粒种子留着。", "路上什么都丢过，唯独这几粒粟种没舍得丢。只要有块地，明年还长得出来。"),
		Person.new("阿获", "广宗流民", 20, [Vector2i(40, 60), Vector2i(43, 59)],
			"我搀您走一段。", "老人背上那只空篓，原是给小孙子坐的。现在孙子长大了，轮到他背老人过河。"),
		"还走得动么？", "看见地就有劲儿。")
