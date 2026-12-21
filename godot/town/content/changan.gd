extends RefCounted
## 长安。茶肆与客栈的行程限在厅内一侧，朱雀门急变后的街坊只往坊里退。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_courts(book)
	_west(book)
	_east(book)
	_makers(book)


static func _courts(book: Cast) -> void:
	var table := book.has("FLAG_T7_BANQUET_DONE")
	var dead := book.has("FLAG_T7_DONG_DEAD")
	var siege := book.has("FLAG_T7_GATE_ALERT") and not book.has("FLAG_CHANGAN_SAVED")
	book.pair("朱雀坊客栈", "chopsticks",
		Person.new("来安", "跑堂", 14, [Vector2i(32, 39), Vector2i(31, 44), Vector2i(34, 45)],
			"那副杯箸留着。" if table else "再添一副杯箸。", "那席酒吃得好久，灯花足足爆了三回。我收拾碗盏时，总觉得该再添一副杯箸。" if table else "掌柜说人少摆一桌，人多便把桌并起来。我把案脚都垫平了，诸位只管坐。"),
		Person.new("鲁媪", "掌灯人", 2, [Vector2i(34, 40), Vector2i(33, 44), Vector2i(31, 37)],
			"灯芯我来挑。", "客人远道来，头一晚总睡不实。我留盏小灯，好教醒来时认得门在哪头。"),
		"西席的灯暗了。", "我瞧见了，小哥。")
	book.pair("朱雀坊客栈外", "wine",
		Person.new("花芦", "酒肆女掌柜", 7, [Vector2i(33, 47), Vector2i(28, 49), Vector2i(29, 54)],
			"空坛子往这头。", "刚有人来讨一瓢水，话没说完，一转头就走了。连街上的脚步声都和平日不同。" if dead else "我们这儿，熟客来了先问今年的酒如何。新客来了先问去岁那坛还有没有。生意好不好，一听便知。", "门外也能坐。"),
		Person.new("窦完", "挽车人", 10, [Vector2i(30, 47), Vector2i(25, 49), Vector2i(26, 53)],
			"劳驾扶着车。", "拉一车酒走石板路，手得稳。掌柜不看我撒没撒，只看坛口那圈泥动了几分。"),
		"车上还空着么？", "再添两坛，得您赶车。")
	book.pair("茶肆", "brewer",
		Person.new("孟小青", "煮茶人", 7, [Vector2i(60, 43), Vector2i(61, 41), Vector2i(62, 44)],
			"添一盏么？", "客人说茶里尝得出家乡的滋味。可他们一个打南面来，一个从北面来，我用的却是同一把水。", "小心盏烫。"),
		Person.new("闵丘", "茶肆主人", 15, [Vector2i(60, 45), Vector2i(59, 47), Vector2i(62, 48)],
			"客官留步。", "昨日这桌客人能坐到傍晚，今日个个坐下没多会儿便往外瞧。茶都还满着呢。" if dead else "门外听着好些人说话，坐到窗边，却只有檐上的雨声。老客人偏爱这个清静。"),
		"这壶续过了么？", "换一壶，别叫客久等。")
	book.pair("茶肆东窗", "guest",
		Person.new("梁仲", "行商", 12, [Vector2i(68, 43), Vector2i(68, 41), Vector2i(70, 43)],
			"我坐片刻。", "我裹着两包蜀布，从汉中一路走来。刚坐定，脚还在桌下自己往前迈。"),
		Person.new("安枚", "卖箸人", 1, [Vector2i(70, 45), Vector2i(70, 41), Vector2i(68, 45)],
			"竹箸成双。", "茶客常拿箸在桌上比画山川，三双是山，四双是水。我就在旁边听着，也认得半条路了。"),
		"这儿去汉中多远？", "且等我再摆双箸。")
	if siege:
		book.alarm("chopsticks", "桌子并到一边！", "后头还能坐人！",
			"长凳搬到墙下，受惊的先歇口气。空着两条过道，哪边都好走。", "灯要留着。屋里的人往外瞧得见家人回来。")
		book.alarm("wine", "把桌案收了！", "车子推开！",
			"几坛酒还摆在路上，再贵也得赶紧挪开。", "我把这车拉到空院子里去，先让人过去。", true)
		book.alarm("brewer", "给孩子腾位置！", "坐里面些！",
			"茶炉熄了，水还热着。谁手凉，先过来捂一捂。", "外头一个个急着进来，我得守着，别教老人孩子摔了。")
		book.alarm("guest", "拿布垫着！", "窗下腾出来！",
			"都是赶路的人，谁手里有块厚布就铺在地上，先让老人坐。", "街上乱起来，我招呼人往里让。一不留神，箸撒了一地。")



static func _west(book: Cast) -> void:
	var siege := book.has("FLAG_T7_GATE_ALERT") and not book.has("FLAG_CHANGAN_SAVED")
	var saved := book.has("FLAG_CHANGAN_SAVED")
	# 南城入口两人隔灯分立。守城时由最后两站退入西坊，留出门洞与城中大道。
	book.pair("西坊南口", "grain",
		Person.new("乌娘", "卖粟妇", 1, [Vector2i(41, 56), Vector2i(31, 61), Vector2i(28, 55)],
			"扛起箩来喽。" if saved else "今日新磨的。", "方才我把铺子托给了个不相识的后生。这会儿回来，连秤上的一把粟都给我留着。" if saved else "西头的老客每月要半斛粟。今儿又多称两升，说是家里从东边来了人。"),
		Person.new("陈实", "磨坊伙计", 14, [Vector2i(44, 59), Vector2i(33, 63), Vector2i(30, 58)],
			"袋口扎好了。", "最小的布袋盛不了几把粟，是留给小孩子的。听见里头沙沙响，他们能乐一路。"),
		"米面沾脸上了。", "难怪人都冲我笑。")
	book.pair("西坊", "scale",
		Person.new("庞丁", "行秤人", 12, [Vector2i(20, 48), Vector2i(22, 43), Vector2i(24, 40)],
			"看准了秤星。", "祖上传下来的衡杆，刻度都叫人摸浅了。父亲让我换根新的，可还有老客人一上手就认得。"),
		Person.new("陆六", "收果伙计", 0, [Vector2i(17, 49), Vector2i(21, 51), Vector2i(22, 48)],
			"大枣甜着呢。", "这一筐没有核儿的枣，多半是我妹妹抠的。她说路上少占两分分量，回头能换个小簪子。"),
		"秤杆平了没有？", "你手还托着盘呢。")
	book.pair("迁户巷", "lock",
		Person.new("水娘", "织席人", 1, [Vector2i(27, 37), Vector2i(25, 33), Vector2i(20, 35)],
			"又能开门做活了。" if saved else "脚下有长篾。", "从洛阳到长安，我换了两回住处。现在这把锁是邻家匠人打的，正配从前那把钥匙。"),
		Person.new("缪方", "篾匠", 9, [Vector2i(24, 38), Vector2i(21, 36), Vector2i(21, 33)],
			"让篾条松一松。", "进长安时家当担在一根扁担上。如今呢，扁担变了檐下的挂杆，日子总算安顿下了。"),
		"门锁好使么？", "顺手，像在老家。")
	book.pair("迁户巷", "oldest",
		Person.new("陆阿婆", "卖浆人", 2, [Vector2i(29, 27), Vector2i(24, 27), Vector2i(20, 27)],
			"喝口热浆吧。", "你看这碗，磕了一道小口。孙儿说别扔，咱们从洛阳带来的东西，数它年纪最大。", "今朝刚磨的。"),
		Person.new("皂角", "帮工少年", 3, [Vector2i(31, 25), Vector2i(27, 25), Vector2i(22, 24)],
			"我能推磨了。", "你还认得我么？阿婆给我做了个新竹圈，没从前那个圆。不过这回我能自己追上了。"),
		"如今这磨重不重？", "不重！我还要转一圈。")
	book.pair("西坊北", "laundry",
		Person.new("冯柯", "漂帛人", 0, [Vector2i(16, 26), Vector2i(12, 25), Vector2i(17, 23)],
			"水别泼路上。", "这一街都是竹竿晾着帛，最前头那匹打了三个结。走得再远，一眼也认得自家。"),
		Person.new("甄氏", "送衣妇人", 7, [Vector2i(19, 25), Vector2i(17, 28), Vector2i(13, 29)],
			"拿衣裳认结。", "我替北边巷子里几家人送衣，先问名字，后认绳结。上回送错两件，两个小的都不肯脱。"),
		"这件打几个结？", "套在你身上那件才对。")
	if siege:
		book.alarm("grain", "别再搬袋子了！", "先带孩子走！",
			"近城门的铺子都收了摊。我家那袋粟撒了也罢，莫有人踩着滑倒。", "那几个孩子朝人堆里钻，我得赶紧把他们喊回来。", true)
		book.alarm("scale", "都往里让些！", "把筐端稳！",
			"我家铺子有个空院，门开着，挤在街上的让他们先进来。", "一筐枣滚得到处都是。我先把路扫出来。", true)
		book.alarm("lock", "门留着！", "跟我进坊！",
			"西头还有人没回来，门先敞着，这回钥匙就搁在家里。", "我得把这些散开的竹篾拿开。来的人牵着孩子，小心脚下。", true)
		book.alarm("oldest", "皂角，过来！", "我扶着您！",
			"这回孩子比我沉得住气，牵着我的手，连碗都不许我端。", "我不会松手了。以前阿婆牵着我跑，今儿我牵着她。", true)
		book.alarm("laundry", "解开晾绳！", "过来歇脚！",
			"寻常走路都认得当头这根绳子。今儿街上人多，先把它解了。", "拿着衣裳认人，总比空喊名字强些。", true)



static func _east(book: Cast) -> void:
	var dead := book.has("FLAG_T7_DONG_DEAD")
	var alert := book.has("FLAG_T7_GATE_ALERT")
	var saved := book.has("FLAG_CHANGAN_SAVED")
	book.pair("朱雀东街", "hay",
		Person.new("杨驰", "牧马人", 10, [Vector2i(64, 58), Vector2i(69, 56), Vector2i(74, 54)],
			"缓过来喽。" if saved else "马头朝外。", "城门那阵声音一停，老马先打了个响鼻。我才晓得自己一直屏着一口气。" if saved else "从关西带来这几匹马，来时个个比我壮。如今离了草场，见着门缝里一棵新草也要争。"),
		Person.new("祁越", "负刍客", 0, [Vector2i(67, 60), Vector2i(71, 58), Vector2i(75, 61)],
			"挑新割的。", "给马送草这点活儿，我家老小都熟。小女儿连每匹马爱吃哪儿的都记得住。"),
		"这匹谁管？", "它自己管自己。")
	book.pair("东城南", "mothers",
		Person.new("曲青", "做鞋人", 1, [Vector2i(63, 62), Vector2i(68, 63), Vector2i(72, 62)],
			"鞋底我再纳一圈。", "孩子长脚快，我每做一双，都先在自己手上量一量。想不到今年，他的脚比我的手掌还长了。"),
		Person.new("陈菱", "扎花小女", 4, [Vector2i(65, 60), Vector2i(68, 58), Vector2i(71, 61)],
			"今夜我也点盏灯。" if saved else "阿姨，送你朵花。", "刚才好多人一齐叫起来，我也喊了一声。阿娘笑得眼泪都流出来啦。" if saved else "我把碎布卷成一朵花，别在娘的鞋面上。她一抬脚，花就开了。"),
		"花要缝多高？", "要走路都看得见！")
	book.pair("东街口", "linen",
		Person.new("任涟", "卖灯人", 7, [Vector2i(76, 49), Vector2i(78, 43), Vector2i(81, 47)],
			"竹骨，素绢。", "起先要彩灯的人多，今儿却都问有没有提得稳、不怕风的。" if dead else "竹骨绷紧了，灯面才画得平整。想画只燕子？等我孙儿回来，他画得最像。"),
		Person.new("郗闻", "篾器匠", 9, [Vector2i(79, 51), Vector2i(83, 52), Vector2i(85, 47)],
			"灯骨放在这头。", "头一回给人做灯架，灯一转，画上的马就跟着人走。阿母喜欢得很，夜里总出去多绕一圈。"),
		"今儿这只画什么？", "就画个团圆月。")
	book.pair("城中大道", "coach",
		Person.new("李宗", "停辇人", 10, [Vector2i(53, 42), Vector2i(56, 45), Vector2i(53, 48)],
			"让一让车。", "路上脚步倒快了，车却都停着。不知是等人，还是躲人。" if dead else "我这车载过文官，也载过卖菜的婆婆。到了石子路上，一样要扶着车轼。"),
		Person.new("徐慎", "抄文小吏", 5, [Vector2i(51, 44), Vector2i(48, 42), Vector2i(48, 38)],
			"莫让纸飘走了。", "北头传来的话，一刻一个样。今儿我只替人写家书，别的一个字也不敢落。" if dead else "我抄的都是打东边来的书信。怀里还揣着一封自己写的，想了三日，也没想好该怎么收尾。"),
		"这封也要寄么？", "等我再添上一行。")
	book.pair("北坊", "well",
		Person.new("郭缨", "汲水人", 0, [Vector2i(36, 24), Vector2i(38, 20), Vector2i(35, 17)],
			"扁担莫撞了人。", "从家到这儿，要在三处巷子转弯。挑着空桶时，拐过第一处便知道隔壁今天早不早起。"),
		Person.new("郭姥", "照看灶火的老妇", 2, [Vector2i(39, 24), Vector2i(36, 19), Vector2i(31, 18)],
			"把桶搁檐下。", "今儿宫门过来的人都不吭声。我烧了一釜热水，任谁来喝，也不多问。" if dead else "这几日燕子在檐下筑巢，灶房里头还没亮灯，它倒先叫醒满院的人。"),
		"又是两满桶？", "今儿要添人吃饭。")
	if alert and not saved:
		book.alarm("hay", "牵到背街去！", "当心缰绳！",
			"那头一声巨响，一群马齐齐扬蹄。先把它们牵离人群。", "草料往巷里堆，空出这条道给人走。", true)
		book.alarm("mothers", "抓紧衣裳！", "阿娘，我在！",
			"街上的人都往这头跑。我得让孩子们抓着我，一个也不能散。", "我攥着阿娘的衣角呢，手心攥出汗了也不放。", true)
		book.alarm("linen", "拿灯照路！", "别踩着人！",
			"灯都摘下来，给夜里赶路的人。没见着家人的，站到亮处来认。", "灯架先支在这儿，谁手里空着，帮我再扶一扶。", true)
		book.alarm("coach", "车别往前赶！", "先让街坊过去！",
			"空车搁这儿也挡路。我往坊里挪一挪，能让过好些人。", "搀着这位老人家，我去前头找他的家人。", true)
		book.alarm("well", "桶都摆这头！", "进来取水吧！",
			"一大早汲来的水，眼下倒派上用场了。来，搭把手。", "来的人里有好些嗓子都喊哑了，一人分半瓢。")
	elif dead and not saved:
		book.alarm("well", "桶提稳了！", "当心街上！",
			"前头有车横在街口，我绕了几道巷才过来。", "问话的人多，答话的人少。你听，满街只剩马蹄响。", true)



static func _makers(book: Cast) -> void:
	if not book.has("FLAG_T7_WORKERS_FREE"):
		return
	book.pair("西坊工棚", "workers",
		Person.new("栾勤", "返家的石工", 9, [Vector2i(22, 16), Vector2i(24, 13), Vector2i(20, 12)],
			"凿子还握得住。", "那夜你们替我解开绳子，我想说好些话，喉咙里却只发出一声响。今儿可算把谢字说出来了。"),
		Person.new("金达", "返家的木匠", 0, [Vector2i(25, 16), Vector2i(28, 14), Vector2i(26, 11)],
			"头顶有天。", "回到家我就把窗棂修了个遍。如今一推窗，能看见太阳从隔壁屋脊上爬起来。"),
		"明儿还一道出工？", "天一亮我就来。")
	if book.has("FLAG_T7_GATE_ALERT") and not book.has("FLAG_CHANGAN_SAVED"):
		book.alarm("workers", "咱们搭把手！", "板子扛起来！",
			"这双手总算做回自己愿做的事了。谁家危墙要撑，喊一声便是。", "我把手边的好木头全扛出来，给街坊们撑起个歇脚处。")
