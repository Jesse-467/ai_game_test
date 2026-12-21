extends RefCounted
## 颍川书院。主考问和藏书楼内不安置闲人，钟声起后学子退到各自的斋舍与檐下。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_pond(book)
	_pines(book)
	_east(book)


static func _pond(book: Cast) -> void:
	var solved := book.has("FLAG_T2_ACADEMY_SOLVED")
	book.pair("书院南门", "newcomers",
		Person.new("裴禾", "游学少年", 5, [Vector2i(44, 60), Vector2i(43, 57), Vector2i(39, 56)],
			"先生几时开讲？", "出门时怕显得寒酸，特地把旧书衣翻个面缝了。谁知来这里一看，人人用的都是旧书。", "听，钟声远了。"),
		Person.new("裴书", "陪读小童", 23, [Vector2i(42, 62), Vector2i(41, 58), Vector2i(37, 56)],
			"书箱可真沉。", "我从家里挑了一块最平的石头，给公子压简用。一路背到这儿，桥下的石头倒更平。"),
		"还剩几卷？", "两卷，还有块石头。")
	book.pair("泮池东畔", "fish",
		Person.new("田小辛", "养鱼杂役", 14, [Vector2i(58, 46), Vector2i(64, 44), Vector2i(67, 46)],
			"红尾的又来了。", "这池里有条红尾鱼，每逢读书声起便浮头。我们笑它也想拜先生。"),
		Person.new("郑婆", "浆衣妇", 2, [Vector2i(60, 45), Vector2i(63, 41), Vector2i(69, 44)],
			"别把袖口打湿。", "我给十来个孩子补过袖口，全是伏案磨破的。成日坐着读书，看来也费衣裳。", "又落了一只鞋。"),
		"红尾的读哪卷？", "它只识个水字。")
	book.pair("南桥外", "paper",
		Person.new("杜长平", "供简商", 12, [Vector2i(51, 61), Vector2i(56, 62), Vector2i(61, 61)],
			"新削的竹简！", "下雨怕简发霉，天晴又怕一头翘。卖书的人没有一日敢不望天。"),
		Person.new("焦木", "削简匠", 9, [Vector2i(52, 63), Vector2i(58, 61), Vector2i(63, 63)],
			"边口都磨过。", "小孩子往往把最下边的简拿来垫手。做工时多顺一下边，就少扎几根刺。"),
		"你带了多少？", "够写满两车。")
	book.pair("西溪浅滩", "readers",
		Person.new("周榭", "抄经生", 5, [Vector2i(31, 46), Vector2i(29, 53), Vector2i(27, 56)],
			"这页终于抄完了。" if solved else "先别吵我。", "有一行写反了。刮去再写，竹简薄得能透光。我把它搁在最末，也算时时自警。"),
		Person.new("崔瑶", "书院送食人", 7, [Vector2i(34, 46), Vector2i(25, 52), Vector2i(23, 56)],
			"麦饭快凉了。", "这位小先生坐在溪边一上午了。我问他要不要饭，他还提笔给我写了个要字。"),
		"这字写得好么？", "先把饭吃了再说。")
	if book.has("FLAG_T2_ACADEMY_ALERT") and not solved:
		book.alarm("newcomers", "门落闩了！", "公子，慢点儿！",
			"头回来求学，连房舍还没认全，忽听钟声大作。我们只好跟着同斋的人。", "我的书箱搁在檐下，别踩着。", true)
		book.alarm("paper", "先把摊收了！", "简牍往里搬！",
			"门房说先不许人进出。简牍放下就是，我们在外头等。", "地上散的全是空白竹简，收齐了才好数。", true)



static func _pines(book: Cast) -> void:
	var chess := book.has("FLAG_T2_CHESS_SOLVED")
	book.pair("松下石台", "chess",
		Person.new("赵叔经", "习弈书生", 5, [Vector2i(20, 42), Vector2i(25, 45), Vector2i(29, 42)],
			"方才那手妙啊。" if chess else "我还得想想。", "棋终了，我却还记着他落子前抬头看松树的神气。好些日子没这么痛快了。" if chess else "我与同窗轮流守着这枰残棋。三天了，来过的人一人留一句，都快凑成一本书。"),
		Person.new("萧垂", "扫径少年", 23, [Vector2i(20, 44), Vector2i(28, 44), Vector2i(30, 39)],
			"松针又落了。", "先生说别动那棋枰。我扫了三天，只好把松针从棋子当中一根根拈出来。"),
		"你也懂棋？", "我认得哪颗没挪过。")
	book.pair("斋舍南廊", "thread",
		Person.new("任茜", "缀简娘子", 1, [Vector2i(28, 31), Vector2i(33, 33), Vector2i(35, 38)],
			"借一绺丝线。", "旧简重编，哪一根线该松，哪一根该紧，指头一摸就知道。乱了先后的字，我可不敢替先生挪。"),
		Person.new("毕恭", "借宿寒士", 5, [Vector2i(31, 32), Vector2i(34, 35), Vector2i(31, 40)],
			"线钱容我缓缓。", "我抄十日书换她一卷旧简。她说有了余钱，再把那十日换回去。"),
		"还要加根绳么？", "这一卷常翻，加吧。")
	book.pair("西斋檐前", "shade",
		Person.new("沈叟", "护竹老仆", 13, [Vector2i(23, 26), Vector2i(20, 31), Vector2i(17, 36)],
			"鞋底先刮净。", "我年轻那阵，西斋门前只有一竿竹子。如今头顶这么一道荫，全是它的子孙。"),
		Person.new("曹良", "斋童", 3, [Vector2i(21, 28), Vector2i(18, 32), Vector2i(19, 35)],
			"我来提桶！", "竹篱后头养着一窝小鸡。我给每只都起了名字，可它们只在开饭时理我。"),
		"背的书还记得？", "记得！先喂鸡！")



static func _east(book: Cast) -> void:
	var locked := book.has("FLAG_T2_ACADEMY_ALERT") and not book.has("FLAG_T2_ACADEMY_SOLVED")
	book.pair("东塾阶前", "lecture",
		Person.new("管植", "讲经先生", 15, [Vector2i(69, 35), Vector2i(65, 38), Vector2i(62, 40)],
			"先把简合上。", "平日人人能背一通。我叫他们合上书，用家乡话给门房老伯讲一回，倒有一半人开不了口。"),
		Person.new("卫知", "东塾弟子", 5, [Vector2i(72, 36), Vector2i(67, 40), Vector2i(63, 42)],
			"这一段该问谁？", "先生说今日轮到我讲。上次听我讲经的只有家里的老黄牛，倒没挑过错。"),
		"昨日讲到哪儿？", "讲到我又说错了。")
	book.pair("东井外径", "supply",
		Person.new("秦嫂", "送茶人", 7, [Vector2i(65, 24), Vector2i(67, 27), Vector2i(73, 33)],
			"小盏还我呀。", "东塾每日少一只茶盏，三日后总能在窗下找到，装着用剩的半盏墨。"),
		Person.new("韩石", "挑担伙计", 14, [Vector2i(68, 25), Vector2i(70, 28), Vector2i(75, 35)],
			"杯底还烫着呢。", "我怕上课时踩得木廊响，只好绕着檐边走。几年下来，竟也听会了几段诗。"),
		"你背一段听听？", "一开口就忘了。")
	book.pair("讲堂外", "rolls",
		Person.new("申和", "归还旧书的门生", 5, [Vector2i(36, 46), Vector2i(34, 41), Vector2i(36, 34)],
			"旧卷别落地。", "这卷书借走时我儿子还没出生。还回来时，他都能替我认字了。"),
		Person.new("袁静", "掌灯人", 11, [Vector2i(34, 44), Vector2i(32, 38), Vector2i(35, 31)],
			"灯芯要短些。", "窗纸近火烤得发黄，我裁了几张新的。先生嫌太白，要留一张旧的，夜里看着眼熟。"),
		"堂上还坐着人吗？", "有人，怕扰着他们。")
	if locked:
		book.alarm("lecture", "都回本斋！", "先生，人数齐了！",
			"廊外既有急事，今日的功课便改在斋中温习。走动时别挤着人。", "往日最盼着散课，今日真叫散了，谁都提不起兴来。", true)
		book.alarm("supply", "这壶茶先放下！", "莫在门边等！",
			"刚才大家忙着收东西，倒了三盏茶。我正去取块干布。", "廊下人多，往空处站，莫堵门。", true)
