extends RefCounted
## 幕间题签与落款。选择权和跨幕判定由故事层保留。
const Seasons = preload("res://core/seasons.gd")
const SCROLLS := {
	"T0": ["甲子春雷动", "一纸黄帛，三十六方闻令而动。史阿将先返洛阳，随身穿戴之物会交还行囊。你与师姐趁夜南行，先赴常山。", "迎春启程", "winter", "winter"],
	"T1": ["夏风将至", "卢植的荐书与那枚玄铁腰牌，指向中原同一座城。颍川书院里，荀文若与郭奉孝可知顾沉舟的下落？", "南下颍川", "epilogue", "spring"],
	"T2": ["秋雨催归", "颍川旧案已明，广宗却有急报传来。路上风雨难测，临行前，还可在此地与故人道别。", "北返广宗", "firelight", "summer"],
	"T3": ["五载磨剑", "宛城风烟渐歇。此去将是五年，故人有各自的前程，你也该回山磨一磨手中剑了。", "再入洛阳", "march", "autumn"],
	"T4": ["宫门暮鼓", "宫门内外尘烟未散，城中已经开始点起夜灯。下一声鼓响过后，朱雀坊便要闭门。", "入夜听更", "oil_lamp", "summer"],
	"T5": ["烽烟连营", "桥头寒风入骨。陈留城门外，驿骑已携讨董檄文连夜出发。", "前赴酸枣", "winter", "winter"],
	"T6": ["关中春早", "长道迢迢。待你越过函谷，再见杏花开时，已是初平三年的春日。", "西入长安", "epilogue", "mist"],
	"T7": ["朱雀孤灯", "长安的风卷过城门。", "重读终卷", "epilogue", "spring"]
}
const ENDINGS := {
	"guhong": ["孤鸿照九州", "秦岭北麓，第一间草庐挂起了孤鸿阁的木匾。顾沉舟亲手磨墨，林昭落笔时，苏清漪正带着一群孩子辨认草药。{founders}\n\n{guests}临别那盏酒里，众人只约了一件事。往后无论身在谁的旗下，剑锋都要替身后的百姓挡一挡风雪。"],
	"qingnang": ["青囊归燕赵", "回燕赵那日，太行山里又下了一场雪。顾沉舟坐在檐下，听两个徒儿为一剂药的名字争个不休。\n\n山径上，晨起有练剑声，暮色里亮着一盏为病家留的灯。后来人们说起孤鸿双侠，只记得他们在这儿一同白了头。"],
	"qunxiong": ["群雄风云起", "长安城外，几条车辙各自伸向远方。{farewell}有人来不及道别，只托人捎来一句珍重。\n\n林昭系紧剑穗，一人一骑踏入晨雾。汉家的旗影在身后渐远，前头又有新的旌旗升起来。"],
	"canyang": ["残阳铁血路", "城门下的火已经熄了。林昭抹去剑上的灰，忽然记起裴无咎临去时那一声笑。\n\n师父回来了。那些倒在乱世里、连姓名都没能留下的人，再也不会回来。残日沉进断垣，林昭背起剑，独自向西走去。"]
}


## 与年表同一揭题时机。卷首续读时只写玩家已经听说的部分。
static func season_title(state: Dictionary) -> String:
	var entry := Seasons.entry(state.currentSeason)
	if entry.has("titleFlag") and not state.worldFlags.get(entry.titleFlag, false):
		return entry.openingTitle
	return entry.title


static func epilogue(state: Dictionary) -> String:
	var page: Array = ENDINGS[state.endingId]
	if state.endingId not in ["qunxiong", "guhong"]:
		return page[1]
	var names := {}
	for person in state.party:
		names[person.id] = person.name
	if state.endingId == "guhong":
		var founders := PackedStringArray()
		for guest in ["mo_heng", "wu_pu", "xiao_qi"]:
			if names.has(guest):
				founders.append(names[guest])
		var line := "" if founders.is_empty() else "%s也留了下来。从秦岭到燕赵，沿途渐渐都有了孤鸿阁的灯火。" % "、".join(founders)
		var guests := PackedStringArray()
		for guest in ["zhao_yun", "dian_wei", "xu_shu", "taishi_ci", "zhou_cang", "gao_shun_ally"]:
			if names.has(guest):
				guests.append(names[guest])
		var pledge := "故人各有去处。" if guests.is_empty() else "%s也来赴了这场酒约。" % "、".join(guests)
		return page[1].format({"founders": line, "guests": pledge})
	var alone := PackedStringArray()
	if names.has("dian_wei"):
		alone.append("典韦要去陈留投曹操")
	if names.has("taishi_ci"):
		alone.append("太史慈将南下江东")
	if names.has("xu_shu") and names.has("zhao_yun"):
		alone.append("徐庶与赵云相约北寻刘备")
	elif names.has("xu_shu"):
		alone.append("徐庶独自北上去寻刘备")
	elif names.has("zhao_yun"):
		alone.append("赵云一骑北上去寻刘备")
	return page[1].format({"farewell": "，".join(alone) + "。" if not alone.is_empty() else ""})
