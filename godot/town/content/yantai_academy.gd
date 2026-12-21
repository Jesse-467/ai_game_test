extends RefCounted
## 燕台学舍。听讲、抄书与煮茶各有两人，中央桥面、讲堂书案和先生身前全空出。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_lecture(book)
	_yards(book)


static func _lecture(book: Cast) -> void:
	var snow := book.winter
	book.pair("讲堂西席", "reading",
		Person.new("韩承", "旁听书生", 5, [Vector2i(42, 26), Vector2i(42, 22), Vector2i(44, 25)],
			"再往炉边坐坐。" if snow else "今晨来得齐。", "每到落雪，先生便把最里头的暖席空出来。赶山路过来的孩子坐上去，脚一晃，檐下便滴答滴答地响。" if snow else "开春后要帮家里翻地，先生把每日的第一遍诵读挪到鸡鸣。早上困得直点头，午后握着锄头倒还能背出来。", "末一句再念一遍。"),
		Person.new("阿和", "学童", 3, [Vector2i(40, 25), Vector2i(41, 23), Vector2i(39, 27)],
			"我也会背了！", "先生教我个长长的字。我写了满满一片木牍才记住，回去想显摆给阿母看，竟又忘了。"),
		"最难写哪个字？", "您刚问我就又忘了！")
	book.pair("西厢藏简室", "bundle",
		Person.new("原稷", "掌简老人", 13, [Vector2i(32, 37), Vector2i(31, 34), Vector2i(35, 36)],
			"绳结留在外边。", "昨夜冷，灯油结了一层。等我捂热灯盏，一旁的孩子早就摸黑给我理好了架子。" if snow else "哪家借的书，只消看编绳的颜色便晓得。今春来借简的人里，又多了三户人家。"),
		Person.new("骆英", "还简学徒", 14, [Vector2i(34, 38), Vector2i(36, 34), Vector2i(32, 36)],
			"这一卷齐着呢。", "读到最要紧的一句，忽然少了一片。问过阿兄才知道，他夹去做书签了。"),
		"绳头还有几寸？", "够打两个结。")
	book.pair("东厢抄书室", "scribe",
		Person.new("商玟", "抄牍人", 5, [Vector2i(59, 37), Vector2i(61, 34), Vector2i(59, 33)],
			"念慢些。", "这卷书写到涿郡南津，我总想添上一句，渡口有个摆船的，晓得沿河十里每一处芦苇荡。"),
		Person.new("钟卿", "送墨人", 1, [Vector2i(62, 37), Vector2i(64, 33), Vector2i(62, 39)],
			"墨搁在窗边。", "上回送墨，袖子还沾着雪。往案上一搭，乌黑一只燕子落在左手边，先生索性给它添了双翅膀。" if snow else "我家孩子见我总往这里跑，也嚷着要来抄书。先叫他在院里蘸水练练手。"),
		"你念到哪一处了？", "还在南津，船没开呢。")



static func _yards(book: Cast) -> void:
	var snow := book.winter
	book.pair("煮茗小舍", "tea",
		Person.new("阿榆", "煮茶妇人", 7, [Vector2i(32, 48), Vector2i(34, 46), Vector2i(33, 50)],
			"歇一会儿再走。", "下雪天这间小屋最热闹，打理茶盏倒比打理炉子还费心。" if snow else "春日来得早，听讲的孩子们都带着刚发的柳条，一个个坐不住。"),
		Person.new("牙儿", "送饭小女", 4, [Vector2i(35, 48), Vector2i(37, 47), Vector2i(38, 50)],
			"饭盒别颠了。", "我给阿兄送饭。今天母亲多装了一个蒸饼，说替我留的。才到学舍，半个就没了。"),
		"半个是给谁吃的？", "一路上有只小雀儿呀。")
	book.pair("钟亭前", "chime",
		Person.new("鲁叟", "守钟人", 15, [Vector2i(59, 25), Vector2i(62, 28), Vector2i(65, 26)],
			"积雪又压低了枝。" if snow else "燕子回来啦。", "头一年来这里，我把钟敲得太早，满院只跑来三只羊。现在不用看太阳，听听讲堂的声儿便知道是什么时辰。"),
		Person.new("卓松", "扫庭小童", 3, [Vector2i(62, 26), Vector2i(65, 29), Vector2i(60, 30)],
			"我数着呢。", "雪从钟架上掉下来，阿翁就叫我敲一声。我想叫满院子的人都来瞧瞧。" if snow else "那对燕子飞进钟亭，钟一响它们飞出去，钟停了它们又回来。"),
		"听完有几声？", "还有一声在耳朵里。")
	book.pair("墨池东廊", "pool",
		Person.new("简棠", "研墨少年", 14, [Vector2i(54, 35), Vector2i(53, 32), Vector2i(55, 40)],
			"当心衣角！", "这片石头平平整整，落笔正合适。写满一面，转身同人说两句话，回过头来又能写了。"),
		Person.new("荆娘", "接孩子的妇人", 1, [Vector2i(55, 38), Vector2i(55, 33), Vector2i(53, 43)],
			"石上凉，站起吧。" if snow else "写你自己的名。", "我等到孩子散学，听他把今日学的念给我。光从这儿走到门口，便能学一句新的。" if snow else "今日他蘸着水写了个春字，地上跑过一串鸭印。先生说，倒比自己写的春更像春了。"),
		"写好了么？", "还差最后一笔。")
