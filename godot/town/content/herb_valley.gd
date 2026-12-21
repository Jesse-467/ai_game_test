extends RefCounted
## 百草谷只有南侧旧圃日常，瀑后秘径与山中隐士不向过路人泄露。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_landing(book)
	_beds(book)


static func _landing(book: Cast) -> void:
	var relieved := book.has("FLAG_T2_PLAGUE_CURED")
	book.pair("药谷渡口", "seed",
		Person.new("木槿", "背药篓的姑娘", 11, [Vector2i(43, 60), Vector2i(41, 57), Vector2i(40, 52)],
			"篓底垫一层布。", "城里的人捎话来，说草棚总算能腾出空席。阿爹听完，坐在门口笑了好半天。" if relieved else "从城里带回话来，说有人连夜都在等信。我把背篓又箍紧了一圈，免得半道散了。"),
		Person.new("向喜", "谷中小徒", 23, [Vector2i(42, 63), Vector2i(39, 59), Vector2i(37, 54)],
			"我背得动！", "我从小就背这只篓子，第一年背它，篓子碰后脚跟。如今背它，已能看见身后的路了。"),
		"背带还勒么？", "早就习惯了。")
	book.pair("石滩", "reed",
		Person.new("韩翁", "护桥人", 13, [Vector2i(52, 61), Vector2i(57, 56), Vector2i(58, 51)],
			"桥板沾着水。", "桥头这块石板是我的座。云一过来，水里照不见影子，我便知道晚饭时候要到了。"),
		Person.new("莫氏", "送茶人", 7, [Vector2i(56, 62), Vector2i(59, 58), Vector2i(61, 52)],
			"竹筒还我呀。", "今天水雾大，桥上看不清人。茶筒里搁一粒小石子，摇一摇，他就知道是我来了。"),
		"晚饭吃什么？", "你先猜。")



static func _beds(book: Cast) -> void:
	var returning := book.has("FLAG_T2_PLAGUE_CURED")
	book.pair("西岸旧圃", "garden",
		Person.new("方素", "山间药农", 1, [Vector2i(27, 49), Vector2i(28, 44), Vector2i(26, 40)],
			"别踩着我那畦。", "谁把我的竹签插乱了？苗儿往外长，名字却老老实实留在原地，倒把我逗笑了。"),
		Person.new("张负", "整畦人", 0, [Vector2i(30, 51), Vector2i(25, 47), Vector2i(25, 42)],
			"石埂又塌一块。", "我爷爷在这里垒的田埂。雨一大，隔两三天就得补。他倒好，拿树影当尺子，一垒就直。"),
		"那边高了。", "看树影，高得正好。")
	book.pair("谷南石梁", "sling",
		Person.new("华青", "医家脚夫", 14, [Vector2i(55, 48), Vector2i(58, 46), Vector2i(59, 49)],
			"让过空担。", "今儿挑进去的是碗，挑出来的还是碗。草棚那头不用我日夜来回跑了。" if returning else "我记不得医家嘴里那些名堂，学会了快走时两边担子都不晃悠。也算帮得上一点忙。"),
		Person.new("卓英", "织带娘子", 7, [Vector2i(57, 50), Vector2i(56, 45), Vector2i(61, 48)],
			"两条带子换着用。", "他们的肩带坏得快，补过六七回，我认得出哪一条归谁。"),
		"又磨断一根？", "这回是扎口的。")
	book.pair("寒潭东岸", "shade",
		Person.new("卫阿媪", "看茶棚的妇人", 2, [Vector2i(66, 43), Vector2i(69, 39), Vector2i(68, 35)],
			"慢些，石头滑。", "雾一进谷，正午也像清晨。我守着这小小一处树荫，一上午能听到七八种鸟叫。"),
		Person.new("柳玄", "歇脚道童", 23, [Vector2i(68, 44), Vector2i(71, 40), Vector2i(69, 37)],
			"还有半壶水。", "峰顶的云团下来了，到水面倒不见了。我一路跟着它，它也一路跟着我。"),
		"认得那声鸟叫么？", "像我师父清喉咙。")
	if not returning:
		book.alarm("sling", "前头还等着呢！", "快接过去！",
			"山路虽远，总归比在棚门口干着急好。", "谁能多替他挑一程？天底下有使不完的力气就好了。")
