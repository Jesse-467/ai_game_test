extends RefCounted
## 函谷关前。远行客、关吏与驮队只在官道歇脚，不进入竹溪或东侧废堡。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_road(book)
	_pass(book)


static func _road(book: Cast) -> void:
	var bells := book.has("FLAG_T6_GANNING_BOND")
	book.pair("南来古道", "panniers",
		Person.new("麻同", "赶驴人", 10, [Vector2i(44, 59), Vector2i(46, 54), Vector2i(48, 51)],
			"驮子两边一般沉。", "这一路它听见铃响便跟着走，今日偏扯着我往人跟前跑。原来铃铛挂在好汉身上。" if bells else "东边一路都是往西走的人。放慢些，让腿脚慢的也能跟上。"),
		Person.new("焦堇", "护货妇人", 1, [Vector2i(47, 57), Vector2i(50, 54), Vector2i(51, 59)],
			"拿稳缰绳。", "两只驮篓，一只装冬衣，一只装夏衣。大伙儿问我走多远，得看这驴肯走多远。"),
		"它又想歇脚？", "是我想歇脚。")
	book.pair("东歇脚处", "boots",
		Person.new("许丁", "补屦人", 9, [Vector2i(58, 54), Vector2i(56, 58), Vector2i(60, 61)],
			"旧带子还能用。", "当年头一回过关，走坏了三双鞋。索性把补鞋的家伙什带上，走到哪儿都有生意。"),
		Person.new("鄢伯", "入关老农", 13, [Vector2i(60, 52), Vector2i(63, 54), Vector2i(64, 59)],
			"放下担子，歇歇。", "家中人问我山那头什么样。我没见过，只把从前门前的麦地说给他们听。"),
		"您脚上还挺合适。", "脚合适，腿不听使唤。")
	book.pair("关谷南坡", "drums",
		Person.new("盂七", "挑柴人", 0, [Vector2i(42, 36), Vector2i(39, 34), Vector2i(41, 30)],
			"山风大！", "早先听见山谷里一阵铃声，接着是金铁响。现在山雀才又敢出来。" if bells else "山谷里头人说句话，半晌才传回来，像背后还有人跟你走一路。"),
		Person.new("闻喜", "卖饼妇", 7, [Vector2i(45, 35), Vector2i(47, 30), Vector2i(44, 27)],
			"饼冷了也管饱。", "我挑着担子到关前卖饼。向谷里喊一嗓子，回音能替我吆喝三遍。"),
		"你倒省力气。", "那也得我自己挑担。")



static func _pass(book: Cast) -> void:
	book.pair("关门下", "seal",
		Person.new("黄持", "验传关吏", 6, [Vector2i(44, 19), Vector2i(39, 22), Vector2i(38, 26)],
			"别把传信折了。", "关上常有老少走散的。喊人切莫只喊名字，带上乡里，一下便有人答应。", "一户一户地来。"),
		Person.new("傅文", "抄录吏", 5, [Vector2i(47, 21), Vector2i(50, 26), Vector2i(46, 24)],
			"说慢些。", "有个孩子告诉我他刚取了个新名字。母亲在旁边急得直摆手，我便把新旧两个都记上。"),
		"这一家记齐了？", "还有个在襁褓里。")
	book.pair("关亭东", "snow",
		Person.new("伍端", "守关卒", 16, [Vector2i(53, 18), Vector2i(56, 22), Vector2i(54, 27)],
			"关下莫留车。", "过关的车太多，绳子一松便往下滑。看见滚动的木轮，赶紧往边上站。"),
		Person.new("徐仲", "戍卒", 17, [Vector2i(55, 16), Vector2i(57, 20), Vector2i(55, 24)],
			"西风凉了。", "值夜时往西望，山一层盖住一层。等到天亮，才知道哪块是云，哪块是石头。"),
		"后队都到齐了？", "有辆车换轮，稍待。")
	if book.has("FLAG_T6_COMPLETED"):
		book.alarm("seal", "车马缓行！", "一家人莫走散！",
			"关门已经放行，前头的人多，行囊自己看好。", "我把这一家的名姓一齐念出来，你也帮我听听漏了谁。")
