extends RefCounted
## 同一座洛阳，秋夜宵禁。留下几户旧识与更人，巡骑哨线、废宅与相府附近全空出。
const Cast = preload("res://town/cast.gd")
const Person = preload("res://town/resident.gd")


static func populate(book: Cast) -> void:
	_south(book)
	_lanes(book)


static func _south(book: Cast) -> void:
	var quiet := book.has("FLAG_T5_CURFEW_CLEAR")
	# 学子离开废宅时还在途中。直到南营放行，街坊才追忆他们经过的情景。
	var safe := book.has("FLAG_T5_GAOSHUN_MET")
	book.pair("永宁里", "hoop",
		Person.new("皂角", "卖浆人之子", 3, [Vector2i(41, 60), Vector2i(39, 62), Vector2i(33, 60)],
			"阿婆，我在。", "我替几个大哥哥把掉下的书拾起来了。书上的字，和阿婆教过我的一样。" if safe else "听见鼓，我就把竹圈收回来了。阿婆还捂着我的耳朵，问我怕不怕。"),
		Person.new("陆阿婆", "卖浆老妇", 2, [Vector2i(38, 60), Vector2i(35, 62), Vector2i(32, 58)],
			"别跑到街上。", "今儿听见人读书，心里竟比听见敲更还踏实。灯芯也给他们留一截吧。" if safe else "竹圈不转了，整条巷子竟静成这样。小儿的手一直攥在我袖子里。"),
		"阿婆，今夜还卖浆么？", "留给过夜的人。")
	book.pair("南城脚", "lamp",
		Person.new("邴铜", "市门鼓吏", 6, [Vector2i(45, 57), Vector2i(42, 62), Vector2i(40, 59)],
			"灯掩住了。", "巡骑的响声远了。今夜这面鼓，还是少敲一回是一回。" if quiet else "白日里敲鼓，有小孩儿来围着看。今夜每敲一遍，就又有一家把门关上。"),
		Person.new("蓟三", "卖鼓槌的伙计", 14, [Vector2i(48, 57), Vector2i(50, 60), Vector2i(53, 62)],
			"轻些走。", "我用破布裹住挑担的铜环，走起来不响。街角有个老人刚睡下。"),
		"听着是几匹马？", "嘘，听不清了。")
	book.pair("旧祠以南", "bundle",
		Person.new("缪方", "避难人", 20, [Vector2i(56, 60), Vector2i(60, 62), Vector2i(64, 60)],
			"只带了个包袱。", "往年进洛阳，我嫌楼台挡着看不清天。今夜楼台都黑着，天却叫浓烟给遮了。"),
		Person.new("水娘", "离家妇人", 1, [Vector2i(58, 59), Vector2i(61, 61), Vector2i(63, 58)],
			"再等一等。", "我家门上的铜锁，钥匙还在袖里。一路摸着它，便觉得随时可以回去。"),
		"你还带着那把钥匙？", "不带，往后拿什么开门？")
	if not quiet:
		book.alarm("lamp", "灯先熄了！", "掩上门！",
			"这一刻马蹄声近得很，靠墙缓一缓再走。", "我是来替鼓吏抬架子的，这会儿架子也顾不得了。", true)
	elif book.has("FLAG_T5_LEFT_MANSION") and not book.has("FLAG_T5_ESCORT_CAO"):
		book.alarm("bundle", "又有马来了！", "把包袱收紧！",
			"怎么才静这么一会儿，又有人扯着嗓子一路喊来？", "这回不等了，先把一家人带离巷口。", true)



static func _lanes(book: Cast) -> void:
	var passed := book.has("FLAG_T5_GAOSHUN_MET")
	book.pair("西市", "bread",
		Person.new("闻饼娘", "胡饼摊主", 7, [Vector2i(20, 52), Vector2i(13, 53), Vector2i(11, 49)],
			"只剩几张冷饼。", "方才那阵金铁响过去，还听见有人哄小孩儿。我把最后两张热饼送去了。" if passed else "以往饼出炉，街对过都闻得见。如今不敢生炊烟，我把饼揣在衣里捂着。"),
		Person.new("郭葭", "送炭人", 0, [Vector2i(17, 54), Vector2i(14, 58), Vector2i(11, 55)],
			"炭篓先搁下。", "不收钱了。灶下也用不着，先把这两篓垫在门后头。"),
		"还有人来买么？", "买的没有，饿的有。")
	book.pair("东坊", "chrysanthemum",
		Person.new("陈二娘", "洗帛人", 1, [Vector2i(75, 54), Vector2i(71, 56), Vector2i(74, 61)],
			"帛都收了。", "往日白帛晒出来，一条巷子都亮。如今怕映着火把的光，只敢晾在屋梁上。"),
		Person.new("蒯婶", "看院老妇", 2, [Vector2i(77, 53), Vector2i(79, 56), Vector2i(83, 59)],
			"小声儿。", "门上那串铜钱叫我用破帛缠住了。今夜屋外有一点声响，屋里人便要惊起一回。"),
		"婶子，今夜住我家吧。", "哎，等我把灯吹了。")
	book.pair("东坊", "pail",
		Person.new("阚五", "箍桶人", 9, [Vector2i(85, 53), Vector2i(82, 55), Vector2i(86, 60)],
			"留着这桶水。", "街坊挨家来借桶，说好明日再还。都还得回来才好。"),
		Person.new("贾斛", "汲水人", 0, [Vector2i(85, 56), Vector2i(84, 62), Vector2i(79, 61)],
			"灯都不点了。", "左邻右舍的水缸，我摸黑也找得着。等天一亮，家家都还有水烧饭。"),
		"隔院的也满了？", "都满了，歇会儿。")
	if book.has("FLAG_T5_CURFEW_CLEAR") and not passed:
		book.alarm("bread", "西头好大动静。", "往门后站！",
			"听见有人在哭，我放下饼想去瞧瞧，叫伙计硬拽了回来。", "这时候劈柴，连斧子落地的声音都惹人怕。", true)
