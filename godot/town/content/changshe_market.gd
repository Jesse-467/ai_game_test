extends RefCounted
## 长社集。街心冲突、药行闭门与疫棚善后三种日子，摊主会记得局势如何变化。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_gate(book)
	_southern_stalls(book)
	_east_west(book)
	_sickbay(book)


static func _gate(book: Cast) -> void:
	var ill := book.has("FLAG_T2_DIANWEI_JOINED") and not book.has("FLAG_T2_PLAGUE_CURED")
	book.pair("南市门外", "porter",
		Person.new("谢阿沅", "赶脚汉", 10, [Vector2i(42, 61), Vector2i(38, 64), Vector2i(33, 61)],
			"下担的往这边。", "我这头驴有个怪脾气，走到集口，总要等卖饼的老伯先掀开蒸屉才肯再走。", "歇脚，歇脚。"),
		Person.new("徐禾", "卖饼翁", 13, [Vector2i(40, 63), Vector2i(36, 62), Vector2i(31, 64)],
			"饼底烙得脆！", "老顾客都认我这只缺角的饼铛。拿到饼后，看看缺口旁多那一块，便是给赶路人的。"),
		"又等着我开锅？", "闻见香的可不只驴。")
	book.pair("南市门外", "letters",
		Person.new("贺新", "郡中书佐", 5, [Vector2i(52, 62), Vector2i(58, 61), Vector2i(62, 64)],
			"信封拿稳。", "才学写信时，觉得非要写满一页才好。如今最想收到的就是‘都好’两个字。"),
		Person.new("宁燕", "送信女", 1, [Vector2i(55, 63), Vector2i(59, 65), Vector2i(63, 62)],
			"乡里捎信来啦。", "一包家书，薄薄几片，竟比装谷子的褡裢还沉。每回见到收信的人，我都得站着陪他们看完。"),
		"家里怎么说？", "说院里添了两只鹅。")
	book.pair("酒肆后街", "jars",
		Person.new("陶松", "封坛伙计", 14, [Vector2i(44, 50), Vector2i(42, 53), Vector2i(37, 52)],
			"酒绳拴好了！", "我去陈留接酒，东家只叮嘱过一句，坛口朝上。回程碰上一条坑道，这句话念了一百回。"),
		Person.new("苏杳", "跑堂妇人", 7, [Vector2i(45, 53), Vector2i(41, 48), Vector2i(35, 50)],
			"慢些，别洒了。", "来铺子里喝酒的，聊得最多的却是家乡井水。临走还要买两坛，说是路上遇到朋友一道喝。"),
		"后院还有几只坛？", "先拿空坛来换。")
	book.pair("集门内", "shoes",
		Person.new("班师傅", "草履匠", 9, [Vector2i(43, 58), Vector2i(39, 57), Vector2i(35, 55)],
			"脚伸来量量。", "我编鞋不问走多远，问路上石子多不多。石头越硬，底子得编得越软。"),
		Person.new("班豆", "挽绳小童", 3, [Vector2i(41, 56), Vector2i(37, 57), Vector2i(32, 56)],
			"麻绳三股齐！", "师父不许我坐地上搓绳，我便把两只脚都搁到凳上。他又说我坐没坐相。"),
		"那双履是谁的？", "不知，还剩一只呢。")
	if ill:
		book.alarm("letters", "谁家等家书？", "先捎个平安！",
			"今日人来得急，长信来不及抄，先替他们写两字报个平安。", "有人守在门外，等我把家里的消息带出来。")
		book.alarm("shoes", "布底的给老人！", "都扎好了！",
			"运来的鞋不够，我把平日送不掉的小号也翻出来了。", "小鞋用细绳，大鞋用粗绳，这会儿看一眼便找得着。", true)



static func _southern_stalls(book: Cast) -> void:
	var restored := book.has("FLAG_T2_MEDICINE_RETURN")
	book.pair("西排布摊", "cloth",
		Person.new("葛锦", "布摊娘子", 7, [Vector2i(28, 48), Vector2i(32, 50), Vector2i(33, 53)],
			"布面没有疵。", "我娘下机时总在边上多留一寸。说是生意人一尺一尺地量，过日子的人一寸一寸地省。"),
		Person.new("封娘", "买布村妇", 1, [Vector2i(30, 50), Vector2i(26, 51), Vector2i(27, 45)],
			"只裁一小段。", "一匹布，三口人都想要新衣。最后做成一幅大门帘，谁过门都算披过新衣了。"),
		"挑青的还是素的？", "素的，绣上两朵花。")
	book.pair("东排杂货", "tools",
		Person.new("邹曲", "竹器贩", 12, [Vector2i(58, 50), Vector2i(61, 49), Vector2i(64, 52)],
			"竹筐结实得很。", "这只筐昨儿装过一头小羊。羊跑了，筐还在。要说它不结实，你看，连根篾都没断。"),
		Person.new("宋天", "修斗人", 9, [Vector2i(60, 52), Vector2i(63, 50), Vector2i(61, 45)],
			"斗底敲一敲。", "别嫌木斗有磕碰，拿来量米的人太多。修的时候最怕把斗底抬高，少量的那几粒，都归了谁呢？"),
		"帮我看看这斗？", "底平，沿儿要齐。")
	book.pair("东市戏棚", "audience",
		Person.new("段雁", "听书小娘", 4, [Vector2i(54, 43), Vector2i(57, 45), Vector2i(62, 43)],
			"下一段呢？", "我等了三天，等他说那武人如何过山。哪知今日一开口，又从他爹那一辈讲起。"),
		Person.new("宋姑", "茶摊妇人", 7, [Vector2i(55, 46), Vector2i(60, 45), Vector2i(64, 41)],
			"小盏一文。", "她不吃茶，日日只来听故事。我要收她一文，她便说要把昨儿那段讲给我听。"),
		"这回谁赢？", "且听下回。")
	book.pair("市口药摊", "basket",
		Person.new("田桃", "买药乡人", 1, [Vector2i(29, 42), Vector2i(33, 40), Vector2i(36, 42)],
			"这下能回家了。" if restored else "价钱怎么又变了？", "回到家，我先要把家里那只报信的鸽子放出去。叫山里的阿兄也知道，药有着落了。" if restored else "走前家里说钱若不够，把一只铜钗押在店里。可今天柜门都没开。"),
		Person.new("刘媪", "老邻人", 2, [Vector2i(28, 44), Vector2i(31, 39), Vector2i(36, 40)],
			"钱袋拿好。", "她老把钱袋掏出来数。我叫她收好，我们两家走了二十里路，至少得有个伴儿。"),
		"听说有了？" if restored else "还要等吗？", "有了，咱们走。" if restored else "再等一会儿吧。")
	book.pair("酒旗东口", "carts",
		Person.new("张曹儿", "担夫", 0, [Vector2i(49, 48), Vector2i(46, 52), Vector2i(50, 55)],
			"扁担往上抬。", "前头那根酒旗总勾我肩上的担子。我一天过七八回，算起来倒比店家还常摸它。"),
		Person.new("牟季", "歇脚商人", 12, [Vector2i(51, 46), Vector2i(48, 51), Vector2i(51, 53)],
			"让过一担货。", "出门十日，坐过车，划过船，到头来还是得求这位大哥替我挑过两条巷子。"),
		"你那担子贵吗？", "不贵，里头是账。")



static func _east_west(book: Cast) -> void:
	var safe := book.has("FLAG_T2_STREET_CLEAR")
	var visited := book.has("FLAG_T2_XUSHU_AWAKENED")
	book.pair("街西碾坊", "mill",
		Person.new("史妪", "看碾老妇", 2, [Vector2i(39, 37), Vector2i(35, 35), Vector2i(30, 37)],
			"推慢些，面才细。", "小石碾是我出嫁时从娘家带来的。磨过的麦子，比我走过的路还要多。"),
		Person.new("罗柯", "学徒", 14, [Vector2i(38, 39), Vector2i(33, 36), Vector2i(28, 35)],
			"筛子搁这儿。", "师傅天天说别快。我若真慢下来，她又要嫌我光顾着听隔壁说书。"),
		"这道面筛了没？", "筛过喽，您摸摸。")
	book.pair("东街竹棚", "fan",
		Person.new("闻乐", "扇贩", 7, [Vector2i(55, 37), Vector2i(59, 36), Vector2i(63, 39)],
			"蒲扇，送凉的！", "扇子卖得最快的时辰在正午。饶是如此，我也要留一把给自己。"),
		Person.new("石稚", "跟娘赶集的孩童", 4, [Vector2i(56, 39), Vector2i(60, 38), Vector2i(65, 37)],
			"给我画只鹞子。", "娘给我这把扇子上画了三只鱼。我一扇，鱼就游起来了。可她怎么只肯画鱼呢？"),
		"这回画的像吗？", "像，翅膀少一只。")
	book.pair("亭外古道", "post",
		Person.new("任捷", "歇马信使", 8, [Vector2i(70, 37), Vector2i(74, 39), Vector2i(78, 38)],
			"等我吹口气。", "原先跑水路，总嫌慢。换了陆路才晓得，马也有想停下来喝口水的时候。"),
		Person.new("鲁节", "亭下小吏", 6, [Vector2i(68, 39), Vector2i(73, 41), Vector2i(77, 40)],
			"驿书交给我。", "来人一听问路，便拿手在空中比画。十个里有八个，把来时的路和去时的路说反了。"),
		"水喝好了？", "人好了，马还没有。")
	book.pair("西村田舍", "farm",
		Person.new("杜老伯", "佃农", 13, [Vector2i(12, 34), Vector2i(9, 28), Vector2i(16, 24)],
			"绳子莫踩。", "方才那个白衣人站在田边，看了半天，竟自己挽了袖子来帮忙。那双手一看就没握过镰刀。" if visited else "田里多一双手，就能早半日收。可学堂里教出来的后生，哪里肯弯腰碰这些泥？"),
		Person.new("杜蓼", "割草女", 1, [Vector2i(12, 37), Vector2i(11, 26), Vector2i(19, 24)],
			"这捆带回家。", "我给小弟编了只草蛐蛐，丢在田里，竟找不到了。等夜里叫起来，大约才认得出。"),
		"吃饭的人够数吗？", "碗多，饭也多。")
	book.pair("西关小桥", "patch",
		Person.new("麻慎", "磨刀人", 9, [Vector2i(21, 37), Vector2i(23, 40), Vector2i(26, 35)],
			"旧剪子也能磨！", "一条街上的剪子我都认得。哪家添了新衣，哪家又要补鞋，一听磨石的声音就知道。"),
		Person.new("尤琼", "挑菜农妇", 1, [Vector2i(22, 35), Vector2i(25, 38), Vector2i(27, 41)],
			"今日的豆最嫩。", "街上都是热灶烟，走一遍下来，篮子里的豆像是也蒸熟了。"),
		"磨过的剪子呢？", "挂你篮把上了。")
	if not safe:
		book.alarm("mill", "快把门掩上！", "师傅，慢些！",
			"街心吵起来了，怕的是街上孩子挤散。", "将碾担靠墙放下，别叫逃过来的人绊倒。", true)
		book.alarm("fan", "小妹别走散！", "娘，我在你身后。",
			"才卖出三把扇子，街上就有人四散奔走。眼下只能先护着孩子。", "我把扇子举起来，娘一眼就能找着我。", true)



static func _sickbay(book: Cast) -> void:
	var alarm := book.has("FLAG_T2_HUA_MET") and not book.has("FLAG_T2_PLAGUE_CURED")
	var clear := book.has("FLAG_T2_PLAGUE_CURED")
	book.pair("北井外街", "buckets",
		Person.new("沙谦", "汲水民夫", 0, [Vector2i(31, 20), Vector2i(33, 17), Vector2i(37, 18)],
			"绳硬，手要紧。", "两桶水挑回去，一桶留在自家，一桶给隔壁。隔壁老两口年轻时，也是这么照应我的。"),
		Person.new("童皓", "修桶匠", 9, [Vector2i(32, 22), Vector2i(36, 16), Vector2i(39, 17)],
			"桶箍又松了。", "常年挑水的人不听声响，脚底一轻，便知道桶漏了。我在这儿守着，免得他们再跑一回。"),
		"桶能用么？", "还得添个木塞。")
	book.pair("北棚檐下", "notes",
		Person.new("孙苏", "医棚看护", 11, [Vector2i(46, 17), Vector2i(44, 23), Vector2i(40, 24)],
			"今天有笑声了。" if clear else "借一张新席。", "有位老人醒来，第一句话就问自家的鸡喂了没有。大家都笑了，笑着笑着又抹眼睛。" if clear else "我把空席一卷卷摆好。来的人若少，今晚还能借给南市睡在檐下的人。"),
		Person.new("华七", "记簿书生", 5, [Vector2i(48, 18), Vector2i(42, 24), Vector2i(39, 22)],
			"别忘了道谢。", "同名同姓的可真不少。我给每一户添记个门前的树，替他们捎信的人便寻得着。"),
		"白杨树下那一家？", "今晨都来过了。")
	book.pair("义诊棚东", "lanterns",
		Person.new("季阿来", "市坊执灯人", 14, [Vector2i(51, 23), Vector2i(54, 26), Vector2i(59, 25)],
			"等晚些再点。", "有人怕黑，有人怕亮。我便把灯面转向墙，留下一点柔光，照得见路就好。"),
		Person.new("董宜", "缝补人", 7, [Vector2i(52, 21), Vector2i(55, 24), Vector2i(60, 27)],
			"这儿还有块干布。", "城里好些人把旧衣送过来，说是用不上了。我一摊开，好几件还泛着新。"),
		"要熄灯么？" if clear else "灯放窗边吗？", "留一盏就够。" if clear else "别晃着孩子。")
	if alarm:
		book.alarm("buckets", "桶先收起来！", "别挤井栏！",
			"大家等水等得心急。我挑着空桶在这儿，能劝住一个是一个。", "井边乱，擦伤了还得劳烦棚里人。", true)
		book.alarm("notes", "空出一副担架！", "刚才是谁家的？",
			"有几户人家今日没露面，托人去看看，兴许也需要搭把手。", "见了家人来问，就先让我知道姓名，免得满院喊。", true)
		book.alarm("lanterns", "添灯！", "快，接一把！",
			"今夜归家的人少，一路灯都得点着。", "衣裳若没地方晾，就给我吧。我搬到外边去。", true)
