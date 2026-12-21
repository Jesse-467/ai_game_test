extends RefCounted
## 洛阳初见。白日人声从市门沿朱雀街向北渐疏；宫中生变之后，收摊避火。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_gate(book)
	_market(book)
	_avenue(book)
	_east(book)


static func _gate(book: Cast) -> void:
	var alarm := book.has("FLAG_T4_COUP")
	book.pair("城南门", "gong",
		Person.new("邴铜", "市门鼓吏", 6, [Vector2i(43, 58), Vector2i(40, 54), Vector2i(42, 61)],
			"暮鼓还早。", "我爷爷总说，满城人都听得见咱们家的鼓。偏偏我娘隔着一重门喊吃饭，我就听不清。", "让挑担的过。"),
		Person.new("蓟三", "卖鼓槌的伙计", 14, [Vector2i(46, 56), Vector2i(50, 53), Vector2i(49, 58)],
			"换根新槌吧。", "街口这面鼓最费槌。碰上进城的孩子，总缠着鼓吏要敲两下。"),
		"今儿这根几斤？", "不沉，敲着试试。")
	book.pair("朱雀大街", "silk",
		Person.new("霍蕙", "缣帛商", 7, [Vector2i(49, 53), Vector2i(54, 59), Vector2i(54, 62)],
			"蜀锦，齐纨！", "今年我把最鲜亮的一匹留给了妹妹。她说旁人一辈子只穿一回嫁衣，叫我多选几日。", "借个日头瞧瞧。"),
		Person.new("戚昭", "买帛客", 12, [Vector2i(52, 55), Vector2i(58, 60), Vector2i(59, 57)],
			"这匹展开瞧。", "洛阳巷子里那一声声叫卖，听着像唱歌。我本没打算买，跟着调子走了两里。"),
		"喜欢哪样花？", "像檐边云彩那样的。")
	book.pair("永宁里", "hoop",
		Person.new("皂角", "卖浆人之子", 3, [Vector2i(36, 53), Vector2i(32, 56), Vector2i(34, 60)],
			"我的竹圈！", "我拿根柳条在圈上打了个结。你若瞧见一个跑起来像瘸腿的圈，那便是我的。", "转呀，转呀！"),
		Person.new("陆阿婆", "卖浆老妇", 2, [Vector2i(38, 51), Vector2i(35, 55), Vector2i(37, 61)],
			"歇歇脚吧。", "儿媳忙着磨豆，把小的托给我。如今我卖一碗浆，得先跑两趟把孙儿捉回来。"),
		"阿婆，等我一等！", "我不动，瞧你能跑多远。")
	if alarm:
		book.alarm("gong", "鸣鼓！闭门！", "把担子都挑开！",
			"今儿鼓声没按平日的时辰来。街上人不知出了什么事，只知道往家跑。", "先扶那位婆婆过街，谁还顾得上数鼓点！")
		book.alarm("silk", "帛都收起来！", "别往北挤！",
			"我妹妹还在巷子里等我。别说挑花样了，这一摊我都不管了。", "家小还住在客舍，得赶紧回去。", true)
		book.alarm("hoop", "阿婆！", "牵紧我的手！",
			"竹圈滚到街心去了，阿婆说今儿就让它去。", "孙儿找到了。别往人堆里看，我得先带他进里门。", true)



static func _market(book: Cast) -> void:
	var alarm := book.has("FLAG_T4_COUP")
	var crafts := book.has("FLAG_T4_MOHENG_AWAKENED")
	book.pair("西市北口", "bread",
		Person.new("闻饼娘", "胡饼摊主", 7, [Vector2i(23, 45), Vector2i(20, 41), Vector2i(14, 41)],
			"饼才出炉！", "小儿每日一早就来拣饼渣。问他要喂几只鸡，他指着自己的肚皮，答得一本正经。", "趁热接住。"),
		Person.new("郭葭", "送炭人", 0, [Vector2i(26, 44), Vector2i(26, 40), Vector2i(22, 42)],
			"炭筐搁哪儿？", "山里挑来的炭，送到市上只换回两筐空篮和六张饼。还有钱呢，给我娘收着。"),
		"要葱么？", "一半有葱，一半留着。")
	book.pair("西市西口", "goblet",
		Person.new("俞人", "鬻漆商", 12, [Vector2i(12, 52), Vector2i(10, 45), Vector2i(11, 55)],
			"看这漆盏！", "底下磨穿的是旧盏，我一直带着它。旁人嫌它坏，我拿它跟客人比新旧。"),
		Person.new("高卉", "采买妇人", 1, [Vector2i(15, 54), Vector2i(18, 53), Vector2i(17, 58)],
			"拿近了看。", "家中年年添一只红盏。小的说，等我们头发白了，光是拿出来摆好便够忙。"),
		"这只也包上？", "给我包红的那只。")
	book.pair("西市南街", "metal",
		Person.new("夏良", "补铜匠", 9, [Vector2i(24, 53), Vector2i(19, 55), Vector2i(20, 60)],
			"今儿真开眼了！" if crafts else "铜环配旧匣！", "我补过半辈子铜器，倒是头一回见有人把木头使得比手指还灵巧。今夜怕睡不着喽。" if crafts else "有人爱新器，我偏爱旧的。盖子上刻过几回名字，一问就是一段家常。", "旧铜换新扣。"),
		Person.new("尹俭", "收旧货的伙计", 14, [Vector2i(27, 55), Vector2i(29, 59), Vector2i(26, 62)],
			"铜扣配好了。", "有位老客每逢朔日就来问有没有一模一样的铜镜。我问他要多少面，他说他家有对双生女。"),
		"这铜环多大？", "套你拇指正合适。")
	book.pair("南巷", "caravan",
		Person.new("严缨", "赶驴脚夫", 10, [Vector2i(17, 61), Vector2i(13, 60), Vector2i(10, 57)],
			"借过，驮着瓷呢。", "头一回来洛阳，走丢了三回。后来才晓得，不必问路，驴子认得卖豆的。"),
		Person.new("花衫", "守摊少年", 3, [Vector2i(20, 62), Vector2i(15, 58), Vector2i(12, 62)],
			"那头驴认我！", "每回它从这儿过，我都把最后一把豆藏起来。你瞧它的耳朵，听见豆子响便竖得直直的。"),
		"你怎么又来啦？", "我来瞧驴，不瞧你。")
	if alarm:
		book.alarm("bread", "撤火！", "让出巷口！",
			"炉里最后几个饼都给孩子分了。柴放得远点，千万别叫火星沾上。", "炭筐先搁着，我得跟着街坊一块儿去打水。", true)
		book.alarm("metal", "炉先熄了！", "只捡要紧的！",
			"铁锤一响像极了街上那通乱鼓。收工吧，明日再做。", "铜镜掉了一面。算了，先顾人。", true)
		book.alarm("goblet", "漆盏快收了！", "不用包了！",
			"方才还想着能卖几只，这会儿只担心哪家火星子溅过来。", "空着手才好赶路。家里小的还在等我呢。", true)
		book.alarm("caravan", "跟着我走！", "把缰绳给我！",
			"一听鼓响，这驴子也知道踢着蹄子往回走了。", "今儿豆子一颗也没剩，我牵着它，说不定能乖些。", true)



static func _avenue(book: Cast) -> void:
	var school := book.has("FLAG_T4_WANGYUE_TAUGHT")
	var letter := book.has("FLAG_T4_COURT_NEWS")
	var palace := book.has("FLAG_T4_COURT_DONE")
	book.pair("武馆西街", "swords",
		Person.new("狄南", "负剑弟子", 16, [Vector2i(37, 46), Vector2i(34, 49), Vector2i(33, 44)],
			"今早见过您！" if school else "手腕压一压。", "先生今日眉头难得舒展，还说我扎马步像棵树。往日可只说像根葱。" if school else "我娘叫我好好练剑，我爹叫我回家看铺。先生说我先把两脚站稳了再想旁的。"),
		Person.new("何临", "磨剑人", 9, [Vector2i(35, 43), Vector2i(36, 39), Vector2i(38, 41)],
			"请看这刃口。", "我喜欢听少年人拔剑的响动。刚来的总拔得又急又响，学久了反倒越来越轻。"),
		"再走一趟给我瞧瞧？", "说好了，别笑。")
	book.pair("武馆南街", "ink",
		Person.new("龚少", "抄书门生", 5, [Vector2i(46, 49), Vector2i(43, 51), Vector2i(49, 47)],
			"风把书吹散了。", "前几日捎书的人一路跑到学舍，帽子跑掉了也没拾。今儿同窗都来打听。" if letter else "先生让我抄百遍静字。我写到第十五遍，隔壁就传来一阵舞剑声。", "镇纸在这里。"),
		Person.new("黄孚", "书肆主人", 15, [Vector2i(48, 50), Vector2i(51, 49), Vector2i(53, 46)],
			"借书留名。", "洛阳城的大字我都认得，只认不得我那小伙计写的账。明日再糊涂，送他到门口练字去。"),
		"这一卷缺了半句。", "你看，是折在里头了。")
	book.pair("宫道西", "palanquin",
		Person.new("费度", "车御", 10, [Vector2i(41, 29), Vector2i(37, 28), Vector2i(35, 32)],
			"车得靠边停。" if palace else "车往里让一让。", "打小跟阿父学御车，头一桩先学挨人催。越是有人催，缰绳越要握稳。"),
		Person.new("赵卓", "候诏郎", 5, [Vector2i(43, 31), Vector2i(40, 33), Vector2i(37, 34)],
			"整一整冠带。", "今早起宫门就不见人出来。平日送浆的老丈也走了，路边摆着空桶。" if palace else "从县里到洛阳花了二十日。到了宫门口，就为行一回礼，我已在心里练了不下百回。"),
		"日头可到正中了？", "离您站定才过一刻。")
	book.pair("鸿都门外", "inkpot",
		Person.new("成珂", "鬻笔客", 12, [Vector2i(47, 34), Vector2i(44, 37), Vector2i(42, 34)],
			"笔管有长短。", "有位大人来挑笔，只试了一个永字。我收摊拣起那片木牍，教儿子临了整整一年。"),
		Person.new("步言", "学舍小吏", 6, [Vector2i(50, 32), Vector2i(52, 29), Vector2i(56, 33)],
			"劳驾借过。", "抄书常要两人对读，我天生嗓门大，同屋一听我开口便知道该交卷了。"),
		"这支尖儿齐么？", "拿去写个永字。")
	if book.has("FLAG_T4_COUP"):
		book.alarm("swords", "师兄，收剑！", "别拔兵刃！",
			"我们在这边帮街坊把门闩上，谁也别单独走。", "我那架子上还搁着几把未开刃的，也得赶紧收起来。", true)
		book.alarm("ink", "先找同窗！", "都到我铺里来！",
			"书还捡得回来，人可走散不得！", "书案都搬下来了，冷暖好歹有处坐。", true)
		book.alarm("palanquin", "勒住马！", "快散开！",
			"那边一声巨响，连跟了我十年的老马也抬了前蹄。", "冠带都挤歪了，哪里还顾得上行礼。", true)
		book.alarm("inkpot", "街北起烟了！", "都往外撤！",
			"笔匣子先不管了，别让小伙计一个人回头。", "刚才还听见同窗在喊，这会儿全是军马声。", true)
	elif book.has("FLAG_T4_BEIHAI_DISGUISED") and not book.has("FLAG_T4_SUBSTITUTED"):
		book.quiet("inkpot", "收声，传书呢。", "当心封泥。",
			"传吏从早到晚过这条街。遇着急件，连挑笔的人也先往边上让。",
			"送信的人脚步快，一眨眼就过去了。谁还顾得上瞧人家什么模样？")



static func _east(book: Cast) -> void:
	var clinic := book.has("FLAG_T4_CLINIC_SOLVED")
	book.pair("东坊", "chrysanthemum",
		Person.new("陈二娘", "洗帛人", 1, [Vector2i(76, 53), Vector2i(73, 56), Vector2i(75, 60)],
			"帛要晾开。", "我们这一巷家家都晾白帛，日头一照，能亮得人睁不开眼。", "借您让一让。"),
		Person.new("蒯婶", "看院老妇", 2, [Vector2i(78, 55), Vector2i(81, 54), Vector2i(83, 58)],
			"慢些走。", "东坊这两天总算安生了。昨儿午睡多睡了半个时辰，差点儿没收上帛。" if clinic else "小儿出门前给门上拴了一串旧铜钱。如今起风一响，我还是以为他回来了。"),
		"阿婆，晒好了么？", "先摸摸帛边儿。")
	book.pair("东坊南", "reed",
		Person.new("魏迟", "笛工", 9, [Vector2i(67, 55), Vector2i(63, 58), Vector2i(62, 62)],
			"听听音准不准。", "我给女儿做了支小笛，吹出来比我这支还高一调。她如今不肯换了。"),
		Person.new("阿荻", "竹器摊主", 7, [Vector2i(69, 53), Vector2i(66, 57), Vector2i(68, 62)],
			"竹篓，竹筐。", "篾条编得细，篮子里便能搁针线。编得疏，也还能装个吹笛子的人。"),
		"给我留根长的。", "给你做笛还是撑衣裳？")
	book.pair("东市外郭", "barrel",
		Person.new("贾斛", "汲水人", 0, [Vector2i(84, 55), Vector2i(86, 51), Vector2i(86, 61)],
			"取水往这儿来。", "这巷子里十六口缸，我一担水能把哪几口灌满，闭上眼也记得。"),
		Person.new("阚五", "箍桶人", 9, [Vector2i(86, 54), Vector2i(84, 60), Vector2i(82, 62)],
			"木桶底儿漏了？", "在家我最怕人喊漏水。出门揽活，倒最爱听这几个字。"),
		"你瞧我这桶……", "你这桶该换啦！")
	if book.has("FLAG_T4_COUP"):
		book.alarm("barrel", "抬水，抬水！", "桶都提过来！",
			"水缸今儿先顾街坊，灌满一口就有人赶来取。", "还能用的全推出来了，有人连淘米盆也抱来了。")
		book.alarm("chrysanthemum", "快收帛！", "门闩搁这儿！",
			"这天儿竟往下飘灰，白的全落了黑点。", "风里都是糊味。你听那串铜钱，响得慌。", true)
		book.alarm("reed", "接住竹筐！", "瞧着脚下！",
			"我这支笛子搁下半天了，耳朵里还都是尖声儿。", "平时这摊子上的东西，我自个儿一会儿就收完。今儿手直抖。", true)
