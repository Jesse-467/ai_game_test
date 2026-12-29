extends "res://menus/views/widgets.gd"
## 阵图册只接收自家已学阵图和出阵者，不读取任何遭遇、敌阵或战场坐标。

const Benefits = preload("res://core/benefits.gd")
const FormationMath = preload("res://core/formation_math.gd")
const Team = preload("res://menus/domain/team_analysis.gd")
const NOTES = preload("res://menus/scenes/FormationNotes.tscn")
const PATTERN = preload("res://menus/scenes/FormationPattern.tscn")
const ORIGINS := {
	"liangyi": "燕赵旧学", "fengshi": "燕赵旧学", "sancai": "涿郡 · 游方道人",
	"heyi": "涿郡 · 雪林交锋", "bagua": "广宗 · 火海护粮",
	"qixing_kill": "颍川 · 宗祠秘窟", "bamen": "广宗 · 卢植手绘底稿"
}
const RANKS := ["前排", "中排", "后排"]
const LANES := ["上", "中", "下"]


func build(actors: Array[Dictionary]) -> Control:
	var captain := Team.leader(actors, host.stats)
	if captain.name.is_empty():
		return null
	var page: VBoxContainer = NOTES.instantiate()
	list.add_child(page)
	write(page, "Heading", "已习阵图", Ink.GOLD).add_theme_font_override("font", Ink.heading())
	var config: Dictionary = db.BATTLE_TUNING.formation
	var guide := "我方朝右，金点为阵眼。站满阵眼后，按场上同伴最高阵法造诣，每 %d 点使阵效提高 %s，零头也按比例计。轻功、回气和起手真气不随共鸣放大。"
	write(page, "Guide", guide % [config.artStep, Benefits.percent(config.bonusPerStep)], Ink.MUTED)
	var layout: GridContainer = page.get_node("%Forms")
	for form in db.FORMATIONS:
		if form.get("enemyOnly", false) or form.id not in state.unlockedFormations:
			continue
		var estimate := FormationMath.amplify(form, captain.rating, config)
		if layout.get_child_count() == 0:
			var label := "当前出阵　·　%s 阵法 %d　·　共鸣 %d%%" % [captain.name, captain.rating, estimate.resonancePct]
			write(page, "Leader", label, Ink.JADE)
		_formation(layout, form, estimate, actors.size())
	page.visible = layout.get_child_count() > 0
	return page if page.visible else null


func _formation(layout: GridContainer, form: Dictionary, estimate: Dictionary, count: int) -> void:
	var needed: int = form.slots.size()
	var tag := "%d 人阵" % needed
	var expected := "结阵后　" + FormationMath.describe(estimate)
	if needed > count:
		tag += "　·　还差 %d 人" % (needed - count)
		expected = "出阵人数不足，暂不能结成此阵。"
	var notes := "基础　" + FormationMath.describe(form)
	var origin: String = ORIGINS.get(form.id, "")
	if not origin.is_empty():
		notes += "\n" + origin
	var leaf := card(layout, form.name, null, Ink.GOLD, tag, _positions(form.slots), expected, notes)
	_pattern(leaf, form.slots)


## 与战场左侧我方一致，第一列在最右侧。图钉无点击区，不代表同伴目前实际站位。
static func _pattern(leaf: Control, slots: Array) -> void:
	var chart: GridContainer = PATTERN.instantiate()
	var header := leaf.get_node("%Image").get_parent()
	header.add_child(chart)
	header.move_child(chart, 0)
	var eye := Ink.box(Ink.GOLD, Ink.TEXT, 2, 8)
	var empty := Ink.box(Color("6c929421"), Color(Ink.MUTED, 0.32), 1, 8)
	for pin: Panel in chart.get_children():
		pin.add_theme_stylebox_override("panel", empty)
	for slot in slots:
		var index := int(slot.row) * chart.columns + chart.columns - 1 - int(slot.col)
		var pin := chart.get_child(index) as Panel
		pin.add_theme_stylebox_override("panel", eye)


static func _positions(slots: Array) -> String:
	var lines := PackedStringArray()
	for column in RANKS.size():
		var ranks := PackedStringArray()
		for lane in LANES.size():
			for slot in slots:
				if slot.col == column and slot.row == lane:
					ranks.append(LANES[lane])
		if not ranks.is_empty():
			lines.append("%s · %s路" % [RANKS[column], "、".join(ranks)])
	return "　".join(lines)
