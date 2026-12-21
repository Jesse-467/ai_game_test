extends RefCounted
## 常山真定。桥西有村居、药庐和田地，桥东有水车、祠堂与果园。

const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_crossing(book)
	_west(book)
	_fields(book)
	_shrine(book)
	_pasture(book)
	if not _bridge_clear(book):
		_evacuation(book)


static func _bridge_clear(book: Cast) -> bool:
	return book.has("FLAG_T1_BRIDGE_SAVED") or book.has("FLAG_T1_ZHAOYUN_JOINED")


static func _evacuation(book: Cast) -> void:
	var known := book.has("FLAG_T1_ROAD_CLEAR")
	if not known:
		book.alarm("well", "快往西山躲！", "小豆子还没回来！",
			"官道上翻了一架木车，幸好车里的人都逃了出来。", "小豆子去西边喊乡勇，路上乱得很，怎么放心让他一个人走！")
	else:
		book.alarm("well", "孩子平安啦！", "快去东边报信！",
			"多谢你把孩子救下来！西栅那儿的铁柱一直等着他的消息。", "铁柱认得小豆子的木牌，见到牌子就知道你们是来帮忙的。")
	book.alarm("reed_mat", "快，抬伤者！", "都往祠堂去！",
		"麻烦让一让，这领席子给伤者躺。", "村西的周老村长也受了伤，乡亲们正想法子找人来瞧。")
	book.alarm("carriers", "快往西山躲！", "桥头还缺人！",
		"一路过来尽是丢下的包袱。看见落单的孩子，记得让他们跟着我走。", "我这就把乡亲们背去西坡。少侠若能帮忙，沿着官道往东走！")
	book.alarm("rice", "子龙哥在东桥！" if known else "桥上还在打！", "乡亲们，快走！",
		"赵家小郎一直守在清溪桥上，求你们快过去帮帮他！" if known else "桥上有人拦着贼兵，咱们赶紧把娃娃带走！",
		"别停在村街上，往东去，过了这排屋就是清溪桥。")
	book.alarm("nets", "先把孩子抱走！", "快，西边有人接！",
		"来不及收网了，让那些娃娃都到岸上来。", "水声太响听不清，你去喊桥西边的人快过来帮忙。")
	book.alarm("ribbons", "阿娘在哪儿？", "当心，别松手！",
		"子龙哥哥叫我们先走。可是我娘还没回来……" if known else "大家都叫我快走，可是我娘还没回来……",
		"大伙儿都往祠堂跑。小妹，攥紧姊姊的手，别走丢了。")
	book.alarm("temple", "老小先进去！", "让一让，留条路！",
		"来得正好，村口危急，能不能去帮帮子龙？" if known else "人多手杂，先替我把这道门扶住！",
		"村里的伤者都抬进了西边乡祠。")
	book.alarm("neighbors", "快到屋里去！", "娘，我在这里！",
		"孩子们都跟着我，莫要落下谁。", "她们都跑得好快，我跟不上。")
	book.alarm("baskets", "东西不要了！", "东边又起火了！",
		"筐子留在这里，能空出手来多抱两个孩子。", "阿婆走不快，我得先送她过去。")


static func _repaired(book: Cast) -> bool:
	return book.has("CLUE_CS_WEDGE") or book.state.get("openedChests", {}).get("chest_waterwheel", false)


static func _crossing(book: Cast) -> void:
	var quiet := _bridge_clear(book)
	var repaired := _repaired(book)
	var meal := "子龙为守桥一早没顾上吃饭。等他歇下了，可得好好喝碗热粥。"
	if book.has("FLAG_T1_VILLAGE_GOODWILL"):
		meal = "喝过我们真定的粟米粥，就是自家人了。你们何时回来，我这灶上的火都给你们留着。"
	elif book.has("FLAG_T1_ZHAOYUN_JOINED"):
		meal = "你们一道出门，他若顾不上吃饭，就说陶家嫂要来念叨他了。"
	book.pair("西桥头", "rice",
		Person.new("陶家嫂", "送饭妇人", 1, [Vector2i(43, 33), Vector2i(42, 30), Vector2i(39, 31)],
			"趁热吃，够分的。" if quiet else "给桥头捎碗饭。",
			meal),
		Person.new("郝童", "送薪少年", 14, [Vector2i(44, 35), Vector2i(44, 38)],
			"我替您送！", "第一锅留给桥口值守的人，第二锅给祠堂的老人。我早上就闻见米香了。"),
		"一路上端稳了么？", "就洒了一小口。")
	book.pair("桥西河埠", "nets",
		Person.new("元清", "收网人", 8, [Vector2i(43, 41), Vector2i(44, 46)],
			"网里全是花瓣。", "春水来得急。往年河上都是桃花，今年还漂来几只不知谁家的木屐。"),
		Person.new("甘棠", "补网女", 1, [Vector2i(40, 41), Vector2i(37, 43), Vector2i(41, 44)],
			"又漏了一目。", "我把撕破的鱼网补完，爹才肯回家歇脚。说是补网，其实是给他找个回家的由头。"),
		"大鱼上钩了？", "好大一枝桃花！")
	# 北渠桃树在水车与民居之间。两人沿北侧渠畔和田埂往返，不在树冠后或屋脊里停工。
	book.pair("水车北渠", "paddles",
		Person.new("石梁", "水车匠", 9, [Vector2i(52, 24), Vector2i(52, 21)],
			"水又上来了！" if repaired else "听，这响声不对。",
			"水车转得这样稳！我去叫渠边那几个后生，一起看看你的好手艺。" if repaired else "南边那架水车总是空转。你若懂些机关门道，能否去看看河湾边的机括？"),
		Person.new("窦苗", "看渠农夫", 0, [Vector2i(55, 24), Vector2i(58, 24)],
			"渠里都是水！" if repaired else "田里可等不得呀。",
			"一大早，青蛙就在新水里叫个不停，听得我心里也直乐。" if repaired else "那水车的吱呀声平日里嫌它吵，如今没了声响，倒教我睡不着觉。"),
		"这下能灌田了？" if repaired else "还得劳烦几趟？",
		"能！够好几畦！" if repaired else "我去找个巧手。")
	book.pair("桥东村口", "ribbons",
		Person.new("蓁蓁", "编绳女", 4, [Vector2i(54, 36), Vector2i(54, 39), Vector2i(57, 37)],
			"这根送给子龙哥。" if quiet else "阿娘叫我别过桥。",
			"这一根青绳是给子龙哥哥的。你瞧，绳结里还藏着一朵最小的桃花。"),
		Person.new("文溪", "村中少女", 1, [Vector2i(57, 35), Vector2i(59, 32)],
			"手伸出来。", "我阿妹不识字，编一根绳子就当是送出一封信。说出去的话忘了也不要紧，绳子在就好。"),
		"姊姊，可好看？", "嗯，再添朵桃花。")
	book.pair("中街", "reed_mat",
		Person.new("索云", "编席人", 13, [Vector2i(32, 35), Vector2i(28, 36), Vector2i(31, 32)],
			"席子铺开看看！", "给祠堂编的席子要宽一些。夜里小孩睡觉不老实，翻个身就滚到地上。"),
		Person.new("童玉", "村中妇人", 7, [Vector2i(33, 38), Vector2i(29, 40)],
			"给我也留一领。", "等这阵风波过去，我想邀几家邻里往河边铺席饮宴。寻个有树荫的好地方。"),
		"这领席够两人么？", "你家那俩，得三领！")


static func _west(book: Cast) -> void:
	var healed := book.has("FLAG_T1_HEALED_ELDER")
	book.pair("药庐南径", "medicine",
		Person.new("白芷", "药庐学徒", 11, [Vector2i(28, 24), Vector2i(31, 25), Vector2i(29, 28)],
			"老丈能说话了！" if healed else "谁能去看看老丈？",
			"苏姑娘肯俯身听一个乡下老人的话，真让人敬重。老丈一直念着她的名字。" if healed else "药庐外头有位受伤的老丈，方才还念叨他田里的秧苗。若有懂医理的同伴，烦请去看看。"),
		Person.new("周大禾", "村长之子", 0, [Vector2i(28, 21), Vector2i(26, 18)],
			"阿父总算笑了！" if healed else "阿父，挺住呀。",
			"家父醒来第一句话竟是问我，门口那篓种子可收好了。托你们的福，又能听他唠叨啦。" if healed else "我守着阿父，他反倒劝我别怕。也不知是谁照顾谁了。"),
		"老丈又咳了么？" if not healed else "老人家想吃什么？",
		"方才已睡下了。" if not healed else "说想吃我娘的饼。")
	book.pair("药庐西坡", "flowers",
		Person.new("何阿蓼", "采药人", 11, [Vector2i(21, 24), Vector2i(16, 25), Vector2i(19, 21)],
			"篓子别倒啦！", "这坡上的草木我都认得。偏是篓子里这朵白花，师父说是小孩子偷偷放的。"),
		Person.new("安媪", "药庐守门人", 2, [Vector2i(21, 21), Vector2i(23, 18)],
			"有客登门呢。", "近来上门的不光是病人，也有过路人来问哪里有地方歇脚。我这把椅子，一日换了十几个人坐。"),
		"谁把白花放进来的？", "那花是送你的呀。")
	book.pair("西里", "well",
		Person.new("姚嫂", "井边妇人", 1, [Vector2i(11, 35), Vector2i(8, 32), Vector2i(12, 31)],
			"筐子放这儿。", "隔壁那口井甜些，这口井凉些。小时候我和弟弟总争着挑甜的那一桶。"),
		Person.new("万喜", "挑担人", 14, [Vector2i(14, 36), Vector2i(18, 35)],
			"一担送到西坡。", "东岸过来的乡亲带了些梨干，非塞给我，说不白喝井水。唉，哪有那么多讲究。"),
		"水挑去哪里？", "有人还在西坡等。")
	book.pair("村西官道", "carriers",
		Person.new("荆婶", "村西乡妇", 1, [Vector2i(17, 37), Vector2i(18, 33), Vector2i(15, 35)],
			"这是谁的包袱？", "逃难时丢的东西全拾在这儿了。一家家来认领，我就知道他们还平安。"),
		Person.new("万山", "搬运后生", 0, [Vector2i(19, 38), Vector2i(23, 39)],
			"我帮您抬回去。", "逃上西山时，背上的老伯轻得叫我发慌。等村里炊烟一起，我得先去给他送一碗饭。"),
		"还剩下几包？", "只剩这一小包啦。")
	book.pair("西北里", "swallows",
		Person.new("李木匠", "修屋匠", 9, [Vector2i(10, 13), Vector2i(9, 8), Vector2i(12, 15)],
			"慢点递上来。", "屋角的燕窝我留着呢。人家飞了那么远回来，总不能教它找不着家。"),
		Person.new("小栩", "木匠学徒", 3, [Vector2i(13, 12), Vector2i(16, 11)],
			"燕子回来啦！", "师父不许我爬上屋顶，我只好在地上等燕子落下来。它们也是一对师徒么？"),
		"瞧见燕窝没有？", "里头有三张嘴！")
	book.pair("桑园", "mulberry",
		Person.new("练娘", "蚕户", 1, [Vector2i(28, 12), Vector2i(26, 9), Vector2i(30, 14)],
			"桑叶才冒尖。", "听说外头乱了。桑树可不管这些，时节一到，该冒芽的照旧冒芽。"),
		Person.new("石榴", "蚕户小女", 4, [Vector2i(31, 12), Vector2i(35, 11)],
			"轻一点，蚕在睡。", "我娘说，屋里的蚕一齐吃起叶子来，像下小雨。我想在那儿听上一夜。"),
		"小家伙睡着没？", "嘘，正做梦呢。")


static func _fields(book: Cast) -> void:
	var repaired := _repaired(book)
	book.pair("西畦", "dike",
		Person.new("狄田", "田间老农", 13, [Vector2i(15, 49), Vector2i(11, 48), Vector2i(16, 45)],
			"听，水来啦！" if repaired else "土还干着呢。",
			"引来的水润到地头了！今年若收成好，头一碗新米饭请你吃。" if repaired else "田畦都已整好，就等溪边那架水车转起来。水车在中桥的东北头。"),
		Person.new("狄丰", "耕田后生", 0, [Vector2i(18, 48), Vector2i(21, 49)],
			"今春风大。", "爹说人得一脚踏实土才算心安。我走过那么多地方，脚底还是最爱这片田。"),
		"今日还挑水么？", "不用啦，水来了！" if repaired else "我多跑几趟。")
	book.pair("西南田埂", "ox",
		Person.new("吴丰", "牧牛人", 10, [Vector2i(9, 58), Vector2i(12, 60), Vector2i(9, 63)],
			"黄牛，回家喽！", "这老牛帮我家耕了十几年田，如今不舍得再催它。它想去哪儿，我就跟着去哪儿。"),
		Person.new("阿早", "牧童", 3, [Vector2i(12, 57), Vector2i(16, 58)],
			"牛背上有只鸟。", "我会吹草叶！上回吹完一曲，连牛都把头转过来了。你要听么？"),
		"牛听懂你的曲了？", "它可比你懂！")
	book.pair("南磨坊", "mill",
		Person.new("费禾", "磨坊主人", 0, [Vector2i(26, 60), Vector2i(29, 63)],
			"慢慢推，别急。", "麦子磨成粉，谷子舂成米，打仗也好，过年也好，总得有人守着这方石头。"),
		Person.new("冉氏", "磨坊主妇", 7, [Vector2i(29, 60), Vector2i(32, 58), Vector2i(28, 56)],
			"先给老弱磨。", "谁家急着上路就先磨谁的，后头没一个有怨言的。真定村的人，嘴硬心软。"),
		"谁家还缺粮？", "去问问南桥那家。")
	book.pair("南渠", "scarecrow",
		Person.new("屈大", "看田人", 13, [Vector2i(31, 48), Vector2i(28, 51), Vector2i(34, 47)],
			"别把鸟全赶走。", "我拿破衣扎了个草人，小麻雀竟在它肩头过了一冬。天一暖，倒替它叫起早来。"),
		Person.new("晨生", "稻田小童", 3, [Vector2i(34, 49), Vector2i(37, 48)],
			"草人又歪啦！", "那草人戴的是阿父旧头巾。从远处跑来，我总想叫一声爹。"),
		"我替它扶正吧！", "轻点，别惊了鸟。")
	book.pair("南桥西岸", "reed",
		Person.new("易舟", "摆渡人", 8, [Vector2i(42, 60), Vector2i(44, 57), Vector2i(41, 55)],
			"过桥小心脚下。", "此地有了桥，渡船便空了。我有时候还来这儿，看过去的人一个个平安到那边。"),
		Person.new("云娘", "赶集妇人", 1, [Vector2i(44, 62), Vector2i(40, 64)],
			"要去东岸么？", "南桥那头的牧场可热闹。要是赶上马驹子撒欢，往边上站站，免得溅一身泥。"),
		"你又来守桥了？", "看你们过河呀。")


static func _shrine(book: Cast) -> void:
	var quiet := _bridge_clear(book)
	book.pair("东祠", "temple",
		Person.new("高里正", "真定里正", 13, [Vector2i(65, 21), Vector2i(66, 24), Vector2i(62, 20)],
			"乡亲们都回家吧。" if quiet else "先让老小进来。",
			"多亏你们一道护住村子。子龙来时，口里问的还是乡亲们的安顿。"),
		Person.new("严陶", "祠堂执事", 5, [Vector2i(68, 21), Vector2i(70, 18)],
			"我再清点一遍。", "清点几回才发觉多了一人。原是隔壁村的小娃迷了路，一直攥着我的衣角。"),
		"一家都在么？", "在，连狗也来了。")
	book.pair("祠前街", "neighbors",
		Person.new("丁娘", "借宿妇人", 1, [Vector2i(66, 27), Vector2i(69, 25)],
			"你看，那是家。" if quiet else "别松开我的手。",
			"一路跌跌撞撞回到自家门前，忽然就站住了。那两扇歪门，怎么看怎么亲。" if quiet else "只带了件小袄和孩子的鞋。若能回家，头一样要取的是夫君留下的书信。"),
		Person.new("小梨", "牵衣小女", 4, [Vector2i(63, 26), Vector2i(61, 24), Vector2i(64, 24)],
			"娘，我没松手。", "娘说，等桥上太平了，就带我去看东边的小马。小马是不是也要跟着娘啊？"),
		"你的小鞋呢？", "挂在你背上呀。")
	book.pair("北桥东岸", "pilgrims",
		Person.new("周砚", "游学书生", 5, [Vector2i(52, 12), Vector2i(56, 13), Vector2i(54, 17)],
			"真定好山水。", "我本想一路游学到洛阳，才走出常山，就听说路上不太平。也好，先教村里的孩子识字。"),
		Person.new("周湛", "随行书童", 23, [Vector2i(55, 11), Vector2i(57, 9)],
			"书箱总算能放下。", "游学可真累。先生每到一处要抄一卷书，我的书箱就比出门时再重一分。"),
		"可想家了？", "想家里的小书箱。")
	book.pair("北桥西岸", "painter",
		Person.new("伏年", "画工", 5, [Vector2i(43, 12), Vector2i(40, 14)],
			"花影入水了。", "我想画山，孩子们偏叫我画鱼。山可不会游走，画鱼倒更费力。"),
		Person.new("宁秋", "洗砚童", 3, [Vector2i(40, 11), Vector2i(38, 9), Vector2i(36, 12)],
			"鱼往这边游！", "水里的桃花是倒的，鱼却不是倒的。先生画的时候，千万别画反了。"),
		"画条大鱼吧！", "那你可得站稳。")
	book.pair("东岭", "song",
		Person.new("孙行", "山居道者", 22, [Vector2i(83, 13), Vector2i(85, 17), Vector2i(79, 12)],
			"且听那山泉。", "从北边石上坐看春水，便知溪流从不走回头路。人却总还惦念故乡。"),
		Person.new("松烟", "山中道童", 23, [Vector2i(86, 12), Vector2i(89, 10)],
			"师父，鹤来啦！", "我叫松烟，因师父捡到我时，灶火上正冒着一缕烟。师父说，我是被饭香招来的。"),
		"那是鹤还是鹭？", "等它落下再问。")


static func _pasture(book: Cast) -> void:
	var safe := book.has("FLAG_T1_ZHANGLIANG_DEFEATED")
	book.pair("桃园", "blossom",
		Person.new("焦桃", "桃园主人", 1, [Vector2i(71, 47), Vector2i(68, 49), Vector2i(73, 44)],
			"莫折开花的枝！", "去年树上只结了三只桃。今年花多，我和阿娘已经盘算好，该给哪家送一篮子。"),
		Person.new("陶媪", "看园老人", 2, [Vector2i(74, 48), Vector2i(76, 46)],
			"春风吹一身粉。", "有人嫌花落得快，我倒盼花落。花谢了，树上才有小桃给孩子们数。"),
		"数清多少朵了？", "风一吹，全乱了。")
	book.pair("东牧场", "foal",
		Person.new("霍九", "驯马人", 10, [Vector2i(82, 48), Vector2i(85, 52), Vector2i(88, 49)],
			"小家伙，回来！", "才生下的这匹马驹，长着四只白蹄。跑过草滩，像四片白云追着它。"),
		Person.new("小荻", "牧场小女", 4, [Vector2i(85, 47), Vector2i(85, 44)],
			"它叫踏云！", "阿父叫我给马驹取名，我想了三日才想出踏云。你可不要告诉他我先叫它小白脚。"),
		"这回叫什么名字？", "踏云，不能再改啦！")
	book.pair("东村路口", "travelers",
		Person.new("申宏", "广宗来客", 12, [Vector2i(85, 35), Vector2i(88, 37), Vector2i(82, 39)],
			"有广宗的消息！",
			"听说广宗营里终于能歇一口气。乡人托我带封信来，叫家里人宽心。" if safe else "我是从广宗赶来的。北军驻在那儿，往来的人比常山还多，家家都在盼平安。"),
		Person.new("迟安", "村口值守", 6, [Vector2i(82, 36), Vector2i(79, 34)],
			"旅人从哪儿来？", "来村子找赵家小郎的人真不少。他从小就热心，见谁有难处，总要停下来问一句。"),
		"那边可还好？", "昨夜好歹睡稳了。" if safe else "都在等家信。")
	book.pair("东岸市集", "baskets",
		Person.new("马姥", "竹筐贩", 2, [Vector2i(66, 36), Vector2i(69, 36)],
			"背篓、菜篮！", "好些人过来买小筐装桃。眼下连桃核都没见着呢，倒是盼头先装满一筐。"),
		Person.new("乔和", "运果人", 14, [Vector2i(63, 37), Vector2i(62, 41)],
			"两只筐换一斗粟。", "孩子们爱跟着我跑，回回都问有没有桃。我只好把两只空筐扣在头上，扮怪人逗他们。"),
		"筐里的桃呢？", "还在树上做梦呢。")
	book.pair("南桥东岸", "letters",
		Person.new("魏明", "代书先生", 15, [Vector2i(53, 61), Vector2i(57, 60)],
			"且慢，墨未干。", "春来写了几十封家书。十封里有九封，开头第一句都是叫人放心。"),
		Person.new("梁月", "等信人", 1, [Vector2i(56, 63), Vector2i(59, 65), Vector2i(54, 65)],
			"帮我再添一句。", "兄长往广宗去了。我想让他早些回来，又怕他惦记家里。想来想去，只好写一句桃花开了。"),
		"添上哪一句？", "家里的桃花开了。")
