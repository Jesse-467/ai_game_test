extends RefCounted
## 涿郡同一批街坊经历冬雪与起事。人物和工作地点不随剧情标记重新洗牌。

const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_inn(book)
	_west_market(book)
	_post_road(book)
	_north(book)
	_south(book)


static func _inn(book: Cast) -> void:
	var cold := book.winter
	var missing := cold and book.has("FLAG_T0_HORSE_SEARCH") and not book.has("FLAG_T0_HORSE_FOUND")
	var returned := book.has("FLAG_T0_HORSE_RETURNED")
	var horse_news := "这匹枣红马认得回家的路。赶车人只要打个盹，醒来准在故乡的柴门前。"
	if missing:
		horse_news = "老赵急坏了。青骢一向温顺，怎会自己跑走？你到客栈西头的马厩看看吧。"
	elif returned:
		horse_news = "西厩那匹青骢又肯吃草了。老赵一宿跑去看了三回，连带着我的枣红马也沾了几口好料。"
	book.pair("客栈前街", "hot_wine",
		Person.new("柳杏", "温酒娘", 7, [Vector2i(42, 36), Vector2i(39, 35), Vector2i(42, 37)],
			"趁热喝一口！" if cold else "米汤熬好了！",
			"盏沿还挂着霜。客官先把手捂热，等酒香上来再喝。" if cold else "东家说，把空酒瓮腾出来盛米汤。今春赶路的，多半都没带盘缠。"),
		Person.new("阿余", "客栈伙计", 14, [Vector2i(39, 36), Vector2i(36, 37), Vector2i(40, 39)],
			"我来端！", "门上那帘子是我娘缝的。您掀帘子时慢点，别让风灌进里头。"),
		"阿余，酒烫好没？" if cold else "阿余，还剩几碗？",
		"再候一会儿！" if cold else "够那一家子喝！")
	book.pair("东厩", "stable",
		Person.new("管松", "马倌", 10, [Vector2i(54, 35), Vector2i(56, 32), Vector2i(59, 35)],
			"掌柜丢马了！" if missing else "慢点，慢点……", horse_news),
		Person.new("范木生", "修车匠", 9, [Vector2i(57, 35), Vector2i(58, 38)],
			"车轮又响了。", "冻得手都握不住木槌，今儿只好借客栈的火盆烘烘。" if cold else "新换的车轮才走三里就糊满了泥。护送乡亲的牛车，得赶在天黑前修好。"),
		"青骢也跑了？" if missing else "枣红又跑了？",
		"快去西厩看看！" if missing else "在你背后呢！")
	book.pair("客栈南巷", "sparrows",
		Person.new("麦穗儿", "巷口小女", 4, [Vector2i(44, 40), Vector2i(47, 42), Vector2i(42, 39)],
			"快看那只麻雀！", "我把碎粟撒在墙根，明早来看。雪上画满了小竹叶，就是它们来过！" if cold else "屋檐下有三只小燕子，张着嘴等娘回来。我也在等我娘。"),
		Person.new("郭豆", "跑腿小童", 3, [Vector2i(47, 40), Vector2i(50, 42), Vector2i(46, 43)],
			"等等我呀！", "阿姊叫我数数街上有几条车辙。可我数着数着，怎么就数到天上的雁去了？"),
		"你把饼都喂了？", "才半块，真的！")
	book.pair("后街井边", "water",
		Person.new("石伯", "挑水翁", 13, [Vector2i(43, 25), Vector2i(40, 24), Vector2i(39, 29)],
			"让一让，水满！", "井绳叫冰裹住了，提一桶水，连半截冬天也提上来。" if cold else "原来挑两担就够一日，近来客栈里借宿的人多，一大早已挑了五担。"),
		Person.new("田九娘", "浣衣妇", 1, [Vector2i(46, 25), Vector2i(47, 22)],
			"风一起就干喽。", "官道上住店的人南腔北调，问起家乡的水，倒是人人都说自家的甜。"),
		"井水还冻手么？", "你来试试便知。")
	book.pair("客栈后街", "pilgrim",
		Person.new("守拙", "过路道童", 23, [Vector2i(52, 25), Vector2i(54, 23), Vector2i(57, 24)],
			"师父呢？", "师父叫我看好行囊，自个儿却跑去听客栈里那位青衣道长讲阵法。"),
		Person.new("清虚子", "云游方士", 22, [Vector2i(55, 25), Vector2i(56, 28)],
			"小友，好身手。" if book.has("FLAG_T0_WON_DAOIST_DUEL") else "行坐皆可修心。",
			"适才那场切磋我可瞧见了，你们连三才守阵都能破，果然有真本领。" if book.has("FLAG_T0_WON_DAOIST_DUEL") else "听说有位青衣道友在客栈里等人切磋。敢上前讨教的，须有些对阵的本事。"),
		"师父，几时上路？", "等你找回草鞋。")


static func _west_market(book: Cast) -> void:
	var cold := book.winter
	book.pair("西市", "cakes",
		Person.new("安嫂", "蒸饼摊主", 7, [Vector2i(25, 35), Vector2i(23, 37)],
			"新出笼的蒸饼！", "小心烫！我把最后两张埋在笼底，留给夜里赶车的老伴儿。" if cold else "这笼饼已有人付钱，说要分给南来北往、腹中空空的孩子。"),
		Person.new("薛五", "磨坊伙计", 14, [Vector2i(28, 35), Vector2i(30, 32), Vector2i(28, 39)],
			"麦面送到了。", "听见石磨咕噜响，就知道坊里还有麦子。最怕的倒是整条街上安安静静。"),
		"还是老价钱？", "你多给张饼就成。")
	book.pair("西市", "stories",
		Person.new("支长庚", "讲古人", 15, [Vector2i(31, 37), Vector2i(33, 40)],
			"且听我慢慢道来！",
			"今儿说燕赵游侠。那人只借过一碗水，十年后竟记得回来还上一口井。"),
		Person.new("柏青", "抄书郎", 5, [Vector2i(33, 37), Vector2i(34, 34), Vector2i(29, 34)],
			"先生慢些说！", "讲古先生每回都把结尾改一点。我这卷竹简上，已经刻了三个收场。"),
		"上回讲到哪了？", "讲到井里有月亮。")
	book.pair("西市布肆", "cloth",
		Person.new("翁媪", "布肆主人", 2, [Vector2i(20, 35), Vector2i(18, 32)],
			"来挑块好布。", "麻布不比绢子好看，胜在经得住磨。你这一路行囊，最好再缝一道边。"),
		Person.new("朱巧", "织户女", 1, [Vector2i(17, 35), Vector2i(15, 37)],
			"线结可别松。", "总想织一幅好花样，才起个头，邻里又有人来托我补冬衣。" if cold else "爹出门时只带了一件短褐。我把他换下来的那件也洗净了，等他回来。"),
		"还缺几尺？", "添三尺，好裁袖。")
	book.pair("西门", "pack",
		Person.new("范驰", "驮队领头", 10, [Vector2i(10, 36), Vector2i(6, 35), Vector2i(11, 32)],
			"都跟上了么？", "来时驮的是盐，回去驮的是布。我的小毛驴最爱回程，闻着布香便走得飞快。"),
		Person.new("胡宽", "行商", 12, [Vector2i(13, 36), Vector2i(9, 39)],
			"又要赶夜路了。", "落雪易辨来时路，雪若不停，旧脚印就无处可寻喽。" if cold else "路上遇见一户人家，孩子搂着只小狗，宁肯自己走，也不肯让车把狗落下。"),
		"数齐了没有？", "别忘了算上我！")
	book.pair("西市南街", "sworn",
		Person.new("陈姑", "酿酒妇", 7, [Vector2i(26, 45), Vector2i(25, 48)],
			"旧瓮有新醅！", "前几日有三位汉子来买酒，没几个钱，唱起歌来倒比谁都快活。" if cold else "还记得来买酒的那三位么？如今竟聚了乡勇。桃花开时，盼他们回来。"),
		Person.new("陆庆", "制履匠", 9, [Vector2i(26, 42), Vector2i(24, 39), Vector2i(22, 43)],
			"草履结实得很！",
			"连关、张二位都对你交口称赞！涿郡的乡人很久没这么热闹了。" if book.has("FLAG_T1_LIUBEI_SPAR") else "西市有位姓刘的后生，编得一手好草履。他说天下路长，脚下可不能马虎。"),
		"你也要跟去么？" if not cold else "刘郎今日来没？",
		"先替他们编双履。" if not cold else "刚往南街去了。")


static func _post_road(book: Cast) -> void:
	var cold := book.winter
	book.pair("东驿", "letters",
		Person.new("曹信", "驿卒", 6, [Vector2i(67, 36), Vector2i(66, 31), Vector2i(71, 35)],
			"有送往洛阳的书！", "近来洛阳的书信封得比往常严，连封泥上的印都一道摞着一道。" if cold else "从冀州来的人打听家书，我翻遍了架子，一封也没寻到。"),
		Person.new("孟书", "传书人", 14, [Vector2i(70, 37), Vector2i(72, 40)],
			"信别淋湿喽。", "旁人写家书总嫌简短。我只写平安二字，娘一瞧这笔迹，便晓得儿子好好的。"),
		"这封送去何处？", "涿郡南门赵家。")
	book.pair("东驿北街", "hoof",
		Person.new("戚驹", "驿马倌", 10, [Vector2i(68, 25), Vector2i(66, 21), Vector2i(65, 27)],
			"好马，莫急。", "这马耳朵可灵，老远听见熟人的脚步，连草料都顾不上嚼。"),
		Person.new("辛翁", "草料户", 13, [Vector2i(71, 24), Vector2i(75, 25)],
			"干草又涨价了。", "雪封了野地，前冬晒的干草正好派上用场。" if cold else "才见新草冒尖，驿里就添了十几匹马，我那几畦青草怕是不够分了。"),
		"这匹挑食得很。", "它等你摸摸呢。")
	book.pair("官道东段", "coal",
		Person.new("冯炭", "樵者", 0, [Vector2i(75, 40), Vector2i(73, 36)],
			"借过，借过！", "背着柴走半日不冷，停下来歇一口气才发觉眉毛都结了冰。" if cold else "山里避难的人多起来了。我留了两捆柴在路旁，给寻不到干枝的人生火。"),
		Person.new("齐娘", "粥棚妇人", 1, [Vector2i(78, 41), Vector2i(80, 44)],
			"柴就堆那儿吧。", "粥里添了几片葵菜叶。小孩子眼尖，瞧着一点绿也能多喝半碗。"),
		"这柴可还干？", "里头一捆是干的。")
	book.pair("东门", "watch",
		Person.new("骆肃", "守门吏", 6, [Vector2i(88, 33), Vector2i(85, 30), Vector2i(87, 34)],
			"过门莫挤！", "午后有风，顺着车辙走便找得到客栈。若见路上有人摔倒，劳烦搭把手。"),
		Person.new("严桥", "归家旅人", 0, [Vector2i(91, 34), Vector2i(90, 37)],
			"总算到涿郡了！", "远看东门只剩个黑点，我还当是雪里一只乌鸦。走近听见乡音，才晓得到家了。" if cold else "我踏着春泥回来了。绕了许多路，只为给老娘报一声平安。"),
		"认得我不？", "严家的大郎！")
	book.pair("驿南坊", "medicine",
		Person.new("纪兰", "采药女", 11, [Vector2i(66, 47), Vector2i(61, 48)],
			"药篓里有只雀！", "今早收药篓，见里头竟窝着一只小雀。它不肯飞，我便带着它逛市。"),
		Person.new("温婆", "卖枣老妇", 2, [Vector2i(69, 48), Vector2i(70, 51)],
			"甜枣换粗粮。", "我家孙儿也喜欢鸟雀。那年攒了一秋的枣核，拿来在窗下摆了只大雁。"),
		"婆婆可有细绳？", "拿去缚药篓吧。")


static func _north(book: Cast) -> void:
	var cold := book.winter
	book.pair("北衙", "bamboo",
		Person.new("郑文", "郡府小吏", 5, [Vector2i(46, 13), Vector2i(43, 12), Vector2i(47, 16)],
			"简牍别弄乱了。", "县里来报雪灾，我连抄了三遍。那些歪歪扭扭的字，全是活生生的人家。" if cold else "这一卷是来投亲的，那一卷是寻亲的。若能从两卷里合出一家人，就不算白忙。"),
		Person.new("韩定", "门下吏", 6, [Vector2i(49, 13), Vector2i(52, 12)],
			"有事往这边来。", "识不得字也不妨，报出乡里姓名，里头那位小郎会替你记。"),
		"谁见了我的笔？", "就在你耳朵上。")
	book.pair("衙前街", "public_notice",
		Person.new("梁实", "郡学门生", 5, [Vector2i(46, 19), Vector2i(49, 22)],
			"慢些念，大伙听。", "布告前挤得连脚也落不下。我替后头的老人家念一遍，听不清再念一遍。"),
		Person.new("田媪", "寻亲老妇", 2, [Vector2i(49, 19), Vector2i(52, 20)],
			"有常山的信么？", "外孙女远嫁真定，说桃花开时来看我。你若经过常山，替我瞧瞧花开了没。"),
		"田婆，您又来了。", "我只听一小会儿。")
	book.pair("西北书院", "school",
		Person.new("沈夫子", "西席先生", 15, [Vector2i(21, 18), Vector2i(22, 15)],
			"温故而知新。", "孩子们总爱问，何谓侠？我叫他们先去替邻家孤老扫扫门前的雪。" if cold else "书院腾出半间屋安顿过路乡亲。孩子们把席子排得整整齐齐，这一课算是学会了。"),
		Person.new("乐正", "书院学童", 3, [Vector2i(24, 18), Vector2i(26, 19), Vector2i(23, 21)],
			"先生，学生记得！", "等我学会写自己的名字，就替我娘给阿父写信。她说要写满整整一束简。"),
		"昨日教的是何字？", "是个大大的义！")
	book.pair("学舍北巷", "paper",
		Person.new("丁朔", "抄经生", 5, [Vector2i(26, 12), Vector2i(28, 9)],
			"墨都冻住了。" if cold else "新抄的家书！", "别嫌我字写得慢，手稳了才少写错。若把一个地名写岔，找人可就难了。"),
		Person.new("孟青", "简牍匠", 9, [Vector2i(29, 12), Vector2i(32, 13)],
			"新刮的竹简！", "竹简一束未必沉，若是写给家里人的，一拿到手，心里可就沉甸甸的。"),
		"再添两枚简吧。", "这回又写给谁？")
	book.pair("东北常平仓", "sacks",
		Person.new("崔卢", "仓廪书佐", 5, [Vector2i(73, 18), Vector2i(71, 15)],
			"一袋、两袋……", "我怕记错数，把每家交的粟都对着人家的面再量一遍。"),
		Person.new("杨谷", "运粮农人", 0, [Vector2i(76, 18), Vector2i(78, 21), Vector2i(74, 22)],
			"空袋也得留着。", "冬天老鼠爱往麻袋里钻，我家的狸奴倒好，跟着钻进去睡觉。" if cold else "我给村里捎几只旧麻袋，春天收拾行李的人家多，指不定谁家正缺。"),
		"还少一只袋。", "在那只狸奴底下！")
	book.pair("北郊", "snow",
		Person.new("常槐", "守林老汉", 13, [Vector2i(10, 12), Vector2i(9, 8), Vector2i(12, 14)],
			"松枝都压弯了。" if cold else "树梢发青啦。", "山里那株老松，和我一样经年风雪。去年它又冒出几枝新芽，比我强。"),
		Person.new("阿栗", "拾枝童子", 3, [Vector2i(13, 12), Vector2i(17, 11)],
			"我给您背一捆！", "阿爷认得每一棵树。我认得树上的每一个鸟窝。"),
		"可听见什么声儿？", "是啄木鸟呀！")


static func _south(book: Cast) -> void:
	var cold := book.winter
	book.pair("码头", "dock",
		Person.new("何橹", "渡船人", 8, [Vector2i(25, 54), Vector2i(28, 57)],
			"今儿不开渡！" if cold else "渡船要走喽！", "河面白得晃眼，船歇了，我倒能腾出两手给小孙女编草蚱蜢。" if cold else "一篙撑过去，不过片刻。可有些人坐在船上，回头望家乡，望得眼都红了。"),
		Person.new("吴缨", "船家女", 1, [Vector2i(28, 54), Vector2i(29, 51), Vector2i(26, 52)],
			"岸边路滑！", "从码头往北走就是西市。买蒸饼记得寻安嫂，她摊前总是最香。"),
		"缆绳可收妥了？", "收好啦，阿父。")
	book.pair("河岸", "fish",
		Person.new("索渔", "渔翁", 8, [Vector2i(16, 59), Vector2i(11, 60), Vector2i(15, 62)],
			"今朝没什么鱼。", "我坐在河边等鱼，岸上的黄狗陪我等。半天过去，连狗也等不住了。"),
		Person.new("辛芹", "卖鱼妇", 7, [Vector2i(19, 60), Vector2i(23, 61)],
			"鱼干换盐！", "剩下的干鱼，我想托驿卒捎给儿子。上回只顾着写信，忘了问他身在何处。"),
		"篓里有几尾？", "一尾，还没睡醒。")
	book.pair("南坊", "weave",
		Person.new("卢纺", "纺线女", 1, [Vector2i(36, 48), Vector2i(33, 50)],
			"线绕手上了。", "我家在客栈正南，每到傍晚，听见街上行人踩雪的声音，就该收工了。" if cold else "开春以来，过路人腰间的包袱一日大过一日。我娘说，那里面装的是家。"),
		Person.new("阿团", "南坊小女", 4, [Vector2i(39, 48), Vector2i(41, 46), Vector2i(37, 51)],
			"我来帮阿姊！", "阿姊教我捻线，我才捻了半根，狸奴竟叼着它跑到西市去了！"),
		"线头谁弄乱了？", "是狸奴！不是我！")
	book.pair("南门", "gate",
		Person.new("许端", "南门亭卒", 6, [Vector2i(45, 63), Vector2i(42, 60), Vector2i(47, 58)],
			"南来的，慢些走。", "若是寻宿处，顺着南北长街走。前头挂着暖灯的，便是醉雪客栈。"),
		Person.new("章俞", "四方客商", 12, [Vector2i(48, 63), Vector2i(51, 61)],
			"投宿哪家好？", "贩布走了半辈子，头回见涿郡下这么大的雪。" if cold else "南边几处集市都散了，我索性把布卖在涿郡，等一封平安信再走。"),
		"客官从何处来？", "从颍川一路北上。")
	book.pair("东南里巷", "courtyard",
		Person.new("邢婆", "守巷老妇", 2, [Vector2i(75, 59), Vector2i(71, 60)],
			"鸡又飞上墙了！", "隔壁留下三只母鸡，叫我看顾几日。这都几个月了，鸡倒是下了不少蛋。"),
		Person.new("蒋三", "篱笆匠", 9, [Vector2i(78, 59), Vector2i(80, 56)],
			"谁家的鸡？", "巷里的篱笆年年都得补。许多人搬走了，我总想着，他们若回来，总该认得自家门。"),
		"你可够得着？", "才够着，它又飞了。")
