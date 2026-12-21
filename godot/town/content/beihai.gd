extends RefCounted
## 北海海风。渡口日用、船家收帆、州驿递牍，街坊看得见奔波却不知章表内情。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_harbor(book)
	_post(book)
	_bazaar(book)


static func _harbor(book: Cast) -> void:
	var departed := book.has("FLAG_T4_BEIHAI_DEPART")
	book.pair("北海津", "rope",
		Person.new("仇青", "船户", 8, [Vector2i(43, 59), Vector2i(39, 57), Vector2i(42, 62)],
			"缆绳吃劲。", "我家三代人都在这儿摇船。风从海上刮来，哪根木桩先响，我闭着眼也知道。", "搭把手！"),
		Person.new("唐叔", "结缆人", 13, [Vector2i(40, 59), Vector2i(35, 57), Vector2i(36, 64)],
			"手心垫块布。", "船家都认得我打的结。一个个结解下来，便知道这船往北海跑过几回。"),
		"还赶得上下一船？", "你自个儿就是船家！")
	book.pair("南埠", "inn",
		Person.new("祝宛", "逆旅主人", 7, [Vector2i(52, 59), Vector2i(56, 57), Vector2i(54, 63)],
			"来歇一晌！", "海边来的客人，头一句总问枕席干不干。内地来的，头一句却问哪儿能看见海。", "床席晒好了。"),
		Person.new("朱纪", "驮货客", 12, [Vector2i(55, 60), Vector2i(57, 64), Vector2i(61, 60)],
			"这篓怕潮。", "今早碰见个赶路的，马蹄溅起一身泥，他隔老远还在回头说得罪了。" if departed else "运来的都是竹器。到这儿换些盐和鱼脯，回去路上就再也瞒不过那条馋狗。"),
		"这回住几夜？", "等风把我这衣衫吹干。")
	book.pair("东栈桥", "shells",
		Person.new("阿砚", "渔家小儿", 3, [Vector2i(66, 60), Vector2i(69, 63), Vector2i(64, 65)],
			"捡了个大贝壳！", "贴在耳朵边能听见海声。阿姐说傻子才听壳，大海就在跟前呢。"),
		Person.new("米珠", "拾贝女", 4, [Vector2i(68, 58), Vector2i(70, 61), Vector2i(68, 65)],
			"有只小蟹。", "你见着那只横着走的么？我给它垒了间小屋，它偏要从窗户里爬出来。"),
		"给你换个白的。", "我偏要这只有花的。")
	book.pair("西船坊", "caulk",
		Person.new("施慎", "修船匠", 9, [Vector2i(32, 59), Vector2i(28, 57), Vector2i(24, 59)],
			"船板翻一面。", "今年换了三块板，去年换了两块。有人问还是不是原先的船，我让他问问水里的鱼。"),
		Person.new("周辛", "扛木人", 0, [Vector2i(30, 60), Vector2i(24, 57), Vector2i(21, 61)],
			"肩上都是木屑。", "头一回跟师傅下水，说是试船。没出五十步，师傅就把篙塞我手里，说该我试试了。"),
		"这木头弯了点。", "弯的才配得上船舷。")



static func _post(book: Cast) -> void:
	var accepted := book.has("FLAG_T4_BEIHAI_ACCEPTED")
	var departed := book.has("FLAG_T4_BEIHAI_DEPART")
	book.pair("郡驿西", "girth",
		Person.new("翟立", "驿骑", 18, [Vector2i(39, 44), Vector2i(34, 41), Vector2i(31, 46)],
			"鞍带别松。", "有一骑天没亮就去了。一路向西，怕是连顿饱饭也赶不上吃。" if departed else "连日海风刮得紧，马耳里也灌满了沙。给它揉揉，它便肯跟着你走。"),
		Person.new("黎忠", "车夫", 10, [Vector2i(41, 42), Vector2i(38, 39), Vector2i(32, 38)],
			"车厢别靠着墙。", "空车走远路，颠起来能把人掀下去。有人肯搭车，我还乐得捎上一程。"),
		"你这车轮圆么？", "圆，路可不平！")
	book.pair("邮亭", "slips",
		Person.new("班桐", "传牍吏", 6, [Vector2i(31, 31), Vector2i(27, 33), Vector2i(26, 27)],
			"封泥莫碰。", "今日接连送出去好几封急书。案上新裁的木牍，一转眼就空了一半。" if accepted else "新来的小吏总问我封泥上写的什么。我说只认去处，别的都不归我看。"),
		Person.new("孔直", "削牍人", 9, [Vector2i(29, 29), Vector2i(24, 30), Vector2i(21, 33)],
			"木屑攒一攒。", "削下来的薄木片，孩子喜欢挑长的弯成圈。回回路过邮亭，都来问我讨。"),
		"还有干的牍么？", "这筐全是，挑吧。")
	book.pair("郡府外街", "shrub",
		Person.new("邱从", "守门军士", 16, [Vector2i(44, 26), Vector2i(40, 23), Vector2i(35, 25)],
			"请下马。", "前街地上水痕深的地方都滑。年初我仗着靴底厚，摔得比谁都响。"),
		Person.new("殷范", "候见士人", 5, [Vector2i(46, 29), Vector2i(50, 26), Vector2i(50, 32)],
			"风翻书页。", "郡府门前的海风也会读书。偏偏比我读得快，刚看一行就替我翻了页。"),
		"又找不着前一篇了？", "刚好，你帮我按住。")
	book.pair("海塘", "gulls",
		Person.new("许双", "守塘人", 8, [Vector2i(64, 40), Vector2i(67, 36), Vector2i(69, 41)],
			"今儿浪高。", "浪头越高，岸上看热闹的人越多。我一天劝人往回走，嘴皮都干了。"),
		Person.new("汤辛", "运盐脚夫", 0, [Vector2i(62, 39), Vector2i(59, 36), Vector2i(55, 39)],
			"空担横着走。", "家里人看肩膀上那条白印，就知道我这趟挑的什么。洗两遍衣裳还泛白呢。"),
		"听见海鸟叫没？", "叫你给我腾个地方。")
	if accepted and not departed:
		book.alarm("girth", "换快马！", "空车先让道！",
			"驿亭刚来人催马，我把脚力好的都牵出来了。", "捎脚行李先卸在这儿。等急行的过去，咱们再走。")
		book.alarm("slips", "再备好几片！", "这筐抬走！",
			"门口这两行脚印还带着潮泥，里面已接连出来催三回了。", "若是平日，刨上几遍才算事。今儿催得紧，得连夜加把劲。")



static func _bazaar(book: Cast) -> void:
	book.pair("海货市", "catch",
		Person.new("桑婆", "鲜鱼行主", 2, [Vector2i(26, 23), Vector2i(20, 22), Vector2i(20, 26)],
			"活的在这头。", "一到潮落就有旧友来，人在摊前问三趟价，最后跟我一块儿坐下聊半日。", "筐里会蹦！"),
		Person.new("申蒲", "晒鲞人", 1, [Vector2i(23, 23), Vector2i(17, 25), Vector2i(15, 23)],
			"鲜鱼挑细的。", "今年家家檐下都多了一排竹架。猫也多了，一到晌午就仰着脸，在街上排成一行。"),
		"鱼尾怎么缺了一截？", "去问那只花猫。")
	book.pair("海货市", "jar",
		Person.new("翁真", "小陶贩", 14, [Vector2i(13, 17), Vector2i(18, 17), Vector2i(21, 16)],
			"罐子里没进沙。", "罐口一敲便知道厚薄。前日几个孩子在摊上敲出一段曲子，我竟也没舍得赶。"),
		Person.new("范七", "船家妇人", 7, [Vector2i(15, 17), Vector2i(11, 22), Vector2i(9, 26)],
			"挑个不倒的。", "船上盛水，细底罐儿一晃就翻。儿子说给它缝双鞋，我想想，还真是个主意。"),
		"给您摆得稳稳的。", "上我船走一趟再说。")
