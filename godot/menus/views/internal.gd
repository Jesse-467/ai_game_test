extends "res://menus/views/widgets.gd"

const Benefits = preload("res://core/benefits.gd")
const Review = preload("res://menus/views/review.gd")


func build(hero: Dictionary, stats: Dictionary) -> void:
	var active: String = db.NEIGONG.get(hero.neigong, {}).get("name", "未主修")
	var detail := "主修　%s　 ·　每次行动前回血 %s　 ·　额外回气 %+d" % [
			active, Benefits.percent(stats.regenPct), stats.qiRegen]
	text_line(tools, detail, 19, Ink.GOLD)
	var columns := grid(list)
	for id in state.unlockedNeigong:
		if db.NEIGONG.has(id):
			_manual(columns, hero, db.NEIGONG[id])
	foot("同伴各自运转一门心法。翻看两门心法的得失，确认后再改修，不耗修为。")


func _manual(parent: Control, hero: Dictionary, manual: Dictionary) -> void:
	var chosen: bool = hero.neigong == manual.id
	var status := "正在运转" if chosen else "已习得"
	var leaf := card(parent, manual.name, host.icon_for(manual.id), Ink.JADE if chosen else Ink.GOLD,
			status, "", "", manual.desc, chosen)
	var handler: Callable = ui.review_action(_consider.bind(hero.id, manual.id))
	var btn := button(actions(leaf), "study_" + manual.id, "当前主修" if chosen else "比较心法",
			Callable() if chosen else handler, not chosen)
	if not chosen:
		btn.tooltip_text = "改修%s\n%s" % [manual.name, ui.compare.manual(hero, manual.id)]


func _consider(page: Review, actor_id: String, id: String) -> void:
	var hero: Dictionary = host.member(actor_id)
	var old: Dictionary = db.NEIGONG[hero.neigong]
	var manual: Dictionary = db.NEIGONG[id]
	page.head(hero.name + "　·　改换主修", manual.name, host.icon_for(id))
	page.line("原修　%s　%s" % [old.name, old.desc], Ink.MUTED)
	page.line("改修　%s　%s" % [manual.name, manual.desc], Ink.JADE)
	page.forecast(ui, hero, ui.compare.manual_changes(hero, id))
	page.line("随时可换回原有心法，不耗修为。", Ink.BLUE, 17)
	page.commit("改修" + manual.name, ui.training.cultivate.bind(actor_id, id))
