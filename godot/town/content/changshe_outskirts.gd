extends RefCounted
## 长社郊野。西路上的乡人、南面汉军与粮车各守一段，北营火场留给巡哨与剧情。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	var clear := book.has("FLAG_T2_ROAD_CLEAR")
	var won := book.has("FLAG_T2_BOCAI_DEFEATED")
	var glow := book.has("FLAG_T2_FIRE_WEST") or book.has("FLAG_T2_FIRE_MIDDLE") or book.has("FLAG_T2_FIRE_EAST")
	_highway(book, clear, won)
	_barley(book, won)
	_baggage(book, won)
	_camp(book, won)
	if glow and not won:
		_call_up(book)


static func _highway(book: Cast, clear: bool, won: bool) -> void:
	book.pair("西头官道", "family",
		Person.new("石四嫂", "推车农妇", 1, [Vector2i(10,35), Vector2i(9,38), Vector2i(11,39)],
			"孩子，跟紧我。", "一车家当扔掉大半，偏这孩子的草笛不肯丢。怕他走散了，叫他隔一阵便吹一声。", "慢着些，鞋松了。"),
		Person.new("小秫", "石家小儿", 3, [Vector2i(11,37), Vector2i(8,39), Vector2i(10,33)],
			"我会吹两调！", "娘说一声是我，三声是催我快走。方才走神，吹成了放牛的调子。"),
		"小秫，回个声。", "在这儿！笛儿也在。")
	if not clear:
		book.alarm("family", "别往人堆里钻！", "娘，我跟着呢！",
			"本来半天能走到集上。如今拉着孩子，走两步就得回头数一遍人。",
			"我把笛子塞在袖口了，手空出来，好牵着娘。", true)
	book.pair("东路树荫", "road_watch",
		Person.new("程仲安", "戍道老卒", 16, [Vector2i(78,36), Vector2i(85,35), Vector2i(81,38)],
			"车靠一边歇。" if won else "西来的靠边走。",
			"昨个还没人敢唱行车的号子。听，今日东头终于有人开腔了。" if won else "行脚的、送信的、牵牲口的，全挤在一条道上。别叫车辕刮着你。"),
		Person.new("许毂", "车轴匠", 9, [Vector2i(81,35), Vector2i(88,37), Vector2i(84,39)],
			"哪家的车楔？", "这枚木楔上有三道刻痕，是我徒弟打的。他手巧，就是爱给自个儿留个记号。"),
		"这一轮能走么？", "转得动，慢些赶。")
	book.pair("官道歇脚处", "baskets",
		Person.new("柴缨", "送饭妇人", 7, [Vector2i(29,37), Vector2i(34,38), Vector2i(32,43)],
			"饭筐放在树下。", "筐底那只碗缺了口，别嫌。我家四口人只有三只碗，这只便由我拿着。"),
		Person.new("冯宗", "征调民夫", 0, [Vector2i(32,36), Vector2i(35,41), Vector2i(29,42)],
			"先给赶车的。", "我在这头接饭，那头递空筐。送走这么多人，自个儿倒没走出这片树荫。", "筐腾出来了！"),
		"又要空筐？", "这回装人家落的鞋。")


static func _barley(book: Cast, won: bool) -> void:
	book.pair("北岸麦田", "harvest",
		Person.new("杨禾生", "长社老农", 13, [Vector2i(10,22), Vector2i(16,25), Vector2i(13,28)],
			"麦穗沉下来了。", "年轻时割完一垄，父亲就准我到渠边蹚会儿水。到如今，渠水还是那样凉。"),
		Person.new("杨叙", "收麦后生", 0, [Vector2i(13,21), Vector2i(18,27), Vector2i(11,26)],
			"割下的扎紧些。", "听说今年有收成的人家愿匀一斗给没田的。我爹嘴上没说，早把斗搁门边了。"),
		"那一束怎么短了？", "给檐下的燕子留些草。")
	book.pair("南岸田埂", "drain",
		Person.new("曹茵", "看渠人", 1, [Vector2i(8,46), Vector2i(12,49), Vector2i(7,53)],
			"水上来喽。", "草叶子搭在水面，漂过我脚边，没过多久就到下家门口。乡里人拿它传开闸的信。"),
		Person.new("韩父", "耕田翁", 13, [Vector2i(11,45), Vector2i(9,50), Vector2i(12,54)],
			"牛若饮足便回。", "那头老牛自小怕鼓声。如今它听惯了，倒是我半夜还会醒。"),
		"你家小牛呢？", "拐去吃谁家的草了。")
	book.pair("废村东埂", "glean",
		Person.new("张巧娘", "拾穗人", 1, [Vector2i(26,47), Vector2i(30,51), Vector2i(34,49)],
			"带回去磨成面。", "麦穗落在泥里，洗两遍还能入口。我把好的单挑出来，留着来年下种。"),
		Person.new("顾七", "村中木工", 9, [Vector2i(29,47), Vector2i(32,53), Vector2i(35,46)],
			"村口该补篱了。" if won else "木板都收好。",
			"房顶烧了些，梁倒还是好的。等人都回来，重盖也不费几日。" if won else "门上的铁环烫得摘不下来，我把两扇门都卸了，先搭个能遮日头的棚。"),
		"梁上缺什么？", "一根横木，两双手。")


static func _baggage(book: Cast, won: bool) -> void:
	book.pair("南营辕门", "messengers",
		Person.new("梁巡", "传令骑卒", 18, [Vector2i(43,39), Vector2i(50,42), Vector2i(51,48)],
			"借过，军书到了。", "信封里装的什么我不知道，只晓得每次送完，马儿总得多添半斗豆子。"),
		Person.new("桑策", "验符军吏", 5, [Vector2i(46,39), Vector2i(52,44), Vector2i(48,47)],
			"来人先报名。", "竹简沾汗，墨一洇，两个姓就能看成一个。营门里总得留个人，专记这些名姓。"),
		"报的是哪一路？", "长社城下回来的。")
	book.pair("南营西帐", "smith",
		Person.new("边铁", "补甲匠", 9, [Vector2i(40,46), Vector2i(38,52), Vector2i(44,55)],
			"缺一片，补一片。", "你摸这札甲，朝里的边都锉平了。穿它的人得走百里路，不能让铁先磨破他的肩。"),
		Person.new("成奂", "甲士", 17, [Vector2i(43,47), Vector2i(39,54), Vector2i(45,51)],
			"这儿还有一副。", "前胸的甲片缺一块我倒看得见，后背缺了什么，便得托付给同伴。"),
		"护肩试过没？", "抬得动胳膊了！")
	book.pair("南营行灶", "kitchen",
		Person.new("马厨", "营中火头", 14, [Vector2i(53,52), Vector2i(55,55), Vector2i(59,58)],
			"换大锅！" if won else "隔一阵搅一回。",
			"刚来了一群饿得说不出话的人。别拦，让他们先坐，我去给锅底添一把火。" if won else "一锅麦饭，一锅汤。等那锅汤开了，排到最后的人也能喝口热的。"),
		Person.new("钟小乙", "舂米民夫", 0, [Vector2i(56,51), Vector2i(58,54), Vector2i(55,57)],
			"盛饭的碗别叠。", "以前在家舂米，娘说我下杵太响。到了营里，竟有人听着我舂米睡着了。"),
		"今夜几锅饭？", "再多一锅也吃得尽。")
	book.pair("南营马场", "remount",
		Person.new("孔芒", "管马人", 10, [Vector2i(65,55), Vector2i(68,59), Vector2i(72,54)],
			"吁，别扯缰。", "白马认的是人，枣马认的是豆子。我空着手过去，准能看出哪一匹更亲我。"),
		Person.new("吕昂", "轻骑", 18, [Vector2i(68,55), Vector2i(72,58), Vector2i(74,53)],
			"马鞯晒干了。", "难得马有一觉好睡。若有人来催，我替它讨半刻工夫。"),
		"它怎么不肯走？", "你衣襟里藏着豆子。")


static func _camp(book: Cast, won: bool) -> void:
	book.pair("南营帅帐", "drum",
		Person.new("祖青", "掌鼓校尉", 19, [Vector2i(60,46), Vector2i(64,42), Vector2i(69,47)],
			"收槌，歇一歇。" if won else "都听着鼓点。",
			"那夜喊杀声盖过了军鼓。今日把破鼓皮换下来，缝作几双履底，倒还耐走。" if won else "举槌要慢，落槌要齐。城头弟兄望着我们，这一声可不能叫风吹散了。"),
		Person.new("胡直", "执旗兵", 16, [Vector2i(62,48), Vector2i(66,43), Vector2i(70,49)],
			"旗绳系牢了。", "这面旗从征以来，换过两处杆子、三道系绳。上面最旧的，是我师父补的那个角。"),
		"看得见我这边么？", "看得见，手别抖。")
	book.pair("南营伤棚", "bandage",
		Person.new("邵素", "随营医女", 11, [Vector2i(49,55), Vector2i(46,57), Vector2i(47,61)],
			"留一盏灯。" if not won else "这位能下地了。",
			"有个伤兵口音重，我听不懂他讲什么。把竹简递过去一看，写的竟是他妹妹的小名。"),
		Person.new("吕和", "送水杂役", 14, [Vector2i(52,54), Vector2i(45,59), Vector2i(50,61)],
			"水来了，接一下。", "扁担搁在门槛上，夜里摸黑进出的都要绊一下。我正找块合适的石头垫在墙边。"),
		"记着那人的话么？", "记着，报个平安。")


static func _call_up(book: Cast) -> void:
	book.alarm("messengers", "营门让道！", "军书先过！",
		"人先过，车随后。传令的快马来去都没工夫勒缰。", "军情急，先记名册，回头再问籍贯。", true)
	book.alarm("drum", "应鼓！", "听令，收旗！",
		"隔着田埂都听得见两头应鼓。旗手看得清我，我便不敢歇。", "眼下只凭鼓声辨令，喊破嗓子也叫风刮走了。")
	book.alarm("bandage", "伤棚空出席子！", "水桶放这边！",
		"挑得动的伸把手，先把伤重的人安稳送进棚。", "棚里一下腾出好几副空担架。外边是谁来了？", true)
	book.alarm("baskets", "离官道远些！", "留神火星子！",
		"篮上盖了湿布，幸而麦饭还没凉。", "风一吹，草灰全落在肩头了。", true)
