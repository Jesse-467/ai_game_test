extends RefCounted
## 济生堂的日常。大夫负责接诊和交易，院中居民只作交谈。

const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_counter(book)
	_waiting(book)
	_front_court(book)
	_garden(book)


static func _counter(book: Cast) -> void:
	var cold := book.winter
	book.pair("济生堂", "scales",
		Person.new("杜蘅", "掌秤药师", 11, [Vector2i(44, 35), Vector2i(44, 31), Vector2i(41, 33)],
			"小满，慢些走。", "入冬天黑得早，小满每收好一包，就点亮一盏灯。堂上可搁不下那么多灯。" if cold
			else "上月还得我替他认柜上的小字，今早他竟挑出一张贴反的签。小满长进得快。"),
		Person.new("小满", "学徒", 3, [Vector2i(42, 36), Vector2i(43, 32), Vector2i(41, 31)],
			"柜签都朝外了！", "我还差一拃才够得着最上层。师姊说，等我长高了，便教我认那一排字。"),
		"铜秤又搁哪儿了？", "师姊，您手里呀！")


static func _waiting(book: Cast) -> void:
	var cold := book.winter
	book.pair("东席", "bench",
		Person.new("陶媪", "候诊的绣娘", 2, [Vector2i(52, 34), Vector2i(50, 36), Vector2i(51, 31)],
			"后生，来坐。" if cold else "花倒开得早。",
			"年轻时我给这铺子绣过门帘。你瞧那片松针，少了两针，是我孙儿闹着要抱。" if cold
			else "今年头一枝桃花是街坊送的。花瓶还是去岁那只，缺口特意转到墙那一边。"),
		Person.new("程弦", "陪母来诊的书生", 5, [Vector2i(53, 32), Vector2i(50, 34), Vector2i(52, 36)],
			"娘，慢点起身。", "我娘说来趟济生堂，只消一盏茶。她和街坊见了面，怕是要喝完一壶。"),
		"阿弦，茶凉了么？", "您那盏我替您捂着。")


static func _front_court(book: Cast) -> void:
	var cold := book.winter
	book.pair("晒药庭", "trays",
		Person.new("邢禾", "拣药伙计", 14, [Vector2i(45, 39), Vector2i(40, 40), Vector2i(39, 38)],
			"匾子留条缝！" if cold else "把空篮搁这儿！",
			"风一大，竹匾就往一块儿挤，听着像谁家在打梆子。" if cold
			else "连着几日阴天，今日总算有了日头。你看，廊下那摞空匾一下子就见底了。"),
		Person.new("蒲三娘", "织篾人", 7, [Vector2i(49, 39), Vector2i(53, 39), Vector2i(50, 41)],
			"留神篾刺。", "药童们认得我的手艺。每只竹匾背后都有三道青篾，那便是我蒲三娘的款。"),
		"又破了一个角。", "递来，两根篾就好。")


static func _garden(book: Cast) -> void:
	var cold := book.winter
	book.pair("百草后圃", "sparrows",
		Person.new("梁翁", "看圃老农", 13, [Vector2i(45, 27), Vector2i(39, 26), Vector2i(43, 28)],
			"雪印还新呢。" if cold else "别踩着新芽。",
			"小雀儿在雪上留了一行小脚印。丫头沿着印子跟过去，一头钻进了我敞着口的背篓里。" if cold
			else "园里的竹签换过几回，朝南那一面晒得白了，背后还能看见我爹当年的字。"),
		Person.new("阿葵", "看圃人的小孙女", 4, [Vector2i(49, 27), Vector2i(51, 28), Vector2i(47, 25)],
			"嘘，别惊了它。" if cold else "爷爷，又发芽啦！",
			"檐上那只雀儿最会装可怜。明明嘴里还叼着一颗红果，又歪着头来瞧我的饼。" if cold
			else "爷爷让我数一数新芽。昨儿我数到十七，今儿刚数到一半，风就把它们吹乱了。"),
		"今儿来了几只雀？", "三只！还有一只躲着。")
