extends RefCounted
## 秋雨中的驿站、北军行辕与河滩。太行道与监军帐由剧情专用。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_postal(book)
	_army(book)
	_bank(book)


static func _postal(book: Cast) -> void:
	var clear := book.has("FLAG_LUZHI_CLEARED")
	book.pair("南驿道", "letters",
		Person.new("杜览", "驿卒", 14, [Vector2i(45, 59), Vector2i(41, 61), Vector2i(42, 56)],
			"总算能发牍了。" if clear else "文牍又湿了。", "小女儿说爹爹出门总带几百封信，回家却一封也不带。这回揣了封专给她的。", "借个干斗笠。"),
		Person.new("樊翁", "驿丞", 13, [Vector2i(42, 59), Vector2i(38, 55), Vector2i(40, 65)],
			"今儿换两回衫。", "这条驿道上我跑了三十年。年轻时遇雨想找屋檐，如今瞧见屋檐便想起那时的快马。"),
		"翁翁，信能捎个口信么？", "成！你念，我替你记。")
	book.pair("驿门外", "shoemaker",
		Person.new("费妪", "编屦人", 2, [Vector2i(51, 58), Vector2i(53, 62), Vector2i(55, 56)],
			"旧鞋底别丢！", "脚板宽的挑左边，脚背高的挑右边。我一眼便看出你是个走远路的。", "试试这双。"),
		Person.new("桃儿", "抱鞋的小童", 4, [Vector2i(53, 60), Vector2i(57, 60), Vector2i(55, 64)],
			"这双有草绳。", "娘叫我送五双鞋。我数了十只，总怕凑起来有两只都是左脚。"),
		"还有双小的呢？", "阿婆，我穿着呢！")
	book.pair("驿庭西廊", "rain",
		Person.new("文修", "量木匠", 9, [Vector2i(30, 46), Vector2i(36, 43), Vector2i(39, 45)],
			"再抬高一寸。", "驿馆旧梁都刻着上回来修的日子，一抬头，一家三辈的名都在。", "这头漏水。"),
		Person.new("盖七", "补瓦人", 0, [Vector2i(33, 46), Vector2i(40, 40), Vector2i(35, 41)],
			"泥别溅到墙上。", "今儿瓦还没动，先从檐沟里掏出两枚鸟蛋。要补屋，得等它们挪窝。"),
		"裂的瓦几片？", "两片。半片在我头上。")
	book.pair("西厩南坡", "straw",
		Person.new("邵丰", "驿厩马夫", 10, [Vector2i(22, 54), Vector2i(26, 59), Vector2i(20, 61)],
			"慢点，慢点。", "黑马爱咬人衣裳，白马爱叼斗笠。昨日借走两匹，归来多一顶草帽。", "草束摊开！"),
		Person.new("赵婆", "送刍人", 1, [Vector2i(19, 54), Vector2i(15, 60), Vector2i(23, 58)],
			"这垛底下干。", "刍草都垫得老高，偏我家那头懒驴不肯走，撂下捆子就躺上去了。"),
		"昨儿那顶旧斗笠呢？", "拿去比比谁的头大。")
	if book.has("FLAG_T3_CAGE_MET") and not book.has("FLAG_T3_CONVOY_WON"):
		book.alarm("letters", "官道上让一让！", "挑担的靠边！",
			"车马一急，泥就往人脸上甩。前儿刚给个小伙子洗了眼。", "听听这车轮，催命似的。带孩子的往我这边站。", true)
		book.alarm("rain", "先把木料撤了！", "檐下接着！",
			"官差打马过来，我这根梁可不敢再横着搁。", "屋角还滴滴答答的，避雨也别靠太近。", true)



static func _drums(book: Cast) -> void:
	if not book.grounds.has("command_tent"):
		return
	var tent: Rect2i = book.grounds.command_tent
	var front := Vector2i(tent.position.x, tent.end.y)
	var vindicated := book.has("FLAG_LUZHI_CLEARED")
	book.pair("北军行辕", "drums",
		Person.new("许乘", "军中鼓手", 16, [front + Vector2i(2, 2), front + Vector2i(2, 6), front + Vector2i(7, 6)],
			"鼓面潮了。", "听说卢中郎的冤情洗清了。营里老人听见这话，腰背都直了三分。" if vindicated else "出征时铜鼓一响，家里三条狗跟了我两里地。眼下隔着雨，哪里还听得见。", "收鼓绳。"),
		Person.new("李稚", "帐前亲卫", 17, [front + Vector2i(11, 1), front + Vector2i(12, 4), front + Vector2i(10, 6)],
			"留心脚下。", "刚调来时分不清营中鼓声，老卒说听不懂便看他。昨儿他鼓还未响便跑去领饭。"),
		"你那鼓还能响么？", "轻轻一拍，伙房也听得见。")


static func _army(book: Cast) -> void:
	_drums(book)
	book.pair("北军东灶", "cook",
		Person.new("屠三", "营中火头", 0, [Vector2i(72, 49), Vector2i(67, 49), Vector2i(69, 43)],
			"大锅靠里。", "北地人爱浓的，南边来的爱稀的。先摇一勺汤，再从底下抄一勺，谁也不挑。", "添柴火喽。"),
		Person.new("杏嫂", "送炊饼的妇人", 7, [Vector2i(75, 49), Vector2i(79, 49), Vector2i(77, 43)],
			"别压着饼。", "饼底那枚小月牙是锅上一个缺口。修锅的说给我抹平，我还不乐意呢。"),
		"又多来几口人？", "数不齐。先留半筐。")
	book.pair("北军马道", "courier",
		Person.new("宋旌", "传骑", 18, [Vector2i(71, 37), Vector2i(79, 35), Vector2i(77, 41)],
			"湿缰绳最滑。", "去年在山里调的这匹马，河水打着旋它也敢过，偏偏怕一只扑翅的鸡。", "让个身。"),
		Person.new("齐况", "军厩看守", 10, [Vector2i(74, 38), Vector2i(66, 40), Vector2i(68, 35)],
			"马鞍别搁泥里。", "昨晚寻了半宿的铜铃。天亮马一低头，自个儿从鬃毛里滚了出来。"),
		"回营还认得路？", "你认不得，它认得。")
	book.pair("南岸", "pontoon",
		Person.new("阮九", "撑篙人", 8, [Vector2i(41, 36), Vector2i(44, 33), Vector2i(48, 37)],
			"涨了快半尺。", "我拿这根篙量了十年水。河每涨一回，篙上添一道痕，我添一根白发。", "岸边石头滑。"),
		Person.new("余敢", "修桥军士", 16, [Vector2i(38, 36), Vector2i(41, 40), Vector2i(45, 42)],
			"换块桥板。", "这桥南头三块木板，一走一响。连哪儿有节疤，我闭上眼都摸得着。"),
		"脚下听出几声？", "三声。还有一声是蛙。")
	if book.has("FLAG_T3_CITY_FALL") and not book.has("FLAG_T3_GUANGZONG_DONE"):
		book.alarm("pontoon", "桥上莫停！", "空出一条道！",
			"这么多双脚过桥，平日载客的船都让到下游去了。", "往来的人挤成一团，要是有人跌了，先伸手扶一把。")



static func _bank(book: Cast) -> void:
	var mercy := book.has("FLAG_YELLOW_TURBAN_MERCY")
	var saved := book.has("FLAG_T3_SAVED_PORRIDGE")
	book.pair("北滩棚市", "cloth",
		Person.new("迟媪", "替人缝衣的老妪", 2, [Vector2i(50, 25), Vector2i(56, 24), Vector2i(57, 19)],
			"破了就再缝。", "昨夜借出去十几件蓑衣。今早有个孩子领着他娘来还，衣上还别了朵野花。" if mercy else "每块补丁四角我都多走一针。谁知这衣裳往后还要跟人走多少路。", "雨要歇了么？"),
		Person.new("高槐", "送衣人", 14, [Vector2i(53, 26), Vector2i(60, 26), Vector2i(58, 22)],
			"认认这件。", "这件青布袄袖口绣了个小鱼钩。失主听说以后，光着脚就跑来认领。"),
		"还有件小褂呢？", "跟大衣裳包一处了。")
	book.pair("北滩草棚", "bowls",
		Person.new("钭全", "陶工", 9, [Vector2i(49, 18), Vector2i(54, 15), Vector2i(59, 17)],
			"碗沿有豁口。", "给军中烧碗，样样得一样重。家里那只歪歪扭扭的，倒是用得最久的。", "两手接稳。"),
		Person.new("柳妇", "洗碗人", 1, [Vector2i(52, 18), Vector2i(58, 14), Vector2i(56, 17)],
			"轻放，莫摔。", "今儿洗了几只没盛过东西的碗。大家能好好站着，就都值当。" if saved else "跟着大伙挪到河滩上，行李只一只包袱。临行我娘还追出来塞给我双筷子。"),
		"这只裂了，给我。", "补得住么？可别扔。")
	book.pair("渡口东巷", "fisher",
		Person.new("侯窄", "结网人", 8, [Vector2i(66, 26), Vector2i(62, 27), Vector2i(69, 26)],
			"网眼歪了。", "河里鱼个头一年比一年小。我把网眼也放大了，就当放它们再长一季。", "压块石头。"),
		Person.new("井大娘", "卖鱼妇", 7, [Vector2i(68, 24), Vector2i(71, 26), Vector2i(67, 20)],
			"筐底还有呢。", "从前摊前最吵，如今吆喝一嗓子倒能听见河对岸的回声。"),
		"今儿能收几尾？", "你手里还缠着一尾呢。")
	book.pair("北岸村居", "chimney",
		Person.new("麻公", "看院老农", 13, [Vector2i(75, 18), Vector2i(70, 16), Vector2i(78, 14)],
			"谁家的鹅？", "早上起来总有只鹅守在柴扉边。自家那几只我都认得，偏偏这只不认得。", "柴门虚掩了。"),
		Person.new("阿簪", "抱柴的小姑娘", 4, [Vector2i(78, 18), Vector2i(82, 20), Vector2i(82, 15)],
			"它跟着我呢。", "它一天跟我走两回，到门口就扭头。阿公说邻家锅里比我们家香。"),
		"今儿可还跟着？", "它早到我前头啦。")
	if book.has("FLAG_T3_CITY_FALL") and not book.has("FLAG_T3_GUANGZONG_DONE") and not mercy:
		book.alarm("cloth", "把衣裳分给小的！", "手拉好，别撒！",
			"我这双老腿没力气了，但愿有人肯抱这几个孩子走一程。", "刚牵住两个，回头又找不见一个。今儿的雨可真大。", true)
		book.alarm("bowls", "碗都放下！", "扶着老人家！",
			"那边一声喊，连这些碗盏都在颤。我在这儿拦着，别叫人挤到碎陶片上。", "那孩子的娘不知在哪儿，先让他跟在我后头。", true)
	elif book.has("FLAG_T3_LIMITED_RESCUE"):
		book.quiet("cloth", "衣裳……收起来吧。", "空着的，先放那儿。",
			"这边还剩一摞补好的衣裳。雨停了，也没见人来取。", "往后要有人来认，我总归在这儿等着。", true)
		book.quiet("bowls", "少了一双筷子。", "别数了。",
			"从前一摞碗总是烧不到人手一只。今朝剩下的这几摞，我看着便心里堵。", "雨歇了，我把碗都洗了。回来的人要吃饭，给他们备着。", true)
