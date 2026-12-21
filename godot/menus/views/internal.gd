extends "res://menus/views/widgets.gd"

const Benefits = preload("res://core/benefits.gd")


func build(hero: Dictionary, stats: Dictionary) -> void:
	var active: String = db.NEIGONG.get(hero.neigong, {}).get("name", "未主修")
	var detail := "主修　%s　 ·　每次行动前回血 %s　 ·　额外回气 %+d" % [
			active, Benefits.percent(stats.regenPct), stats.qiRegen]
	text_line(tools, detail, 19, Ink.GOLD)
	var columns := grid(list)
	for id in state.unlockedNeigong:
		if db.NEIGONG.has(id):
			_manual(columns, hero, db.NEIGONG[id])
	foot("同伴各自运转一门心法。改换主修不耗修为，悬停可对照变化。")


func _manual(parent: Control, hero: Dictionary, manual: Dictionary) -> void:
	var chosen: bool = hero.neigong == manual.id
	var status := "正在运转" if chosen else "已习得"
	var leaf := card(parent, manual.name, host.icon_for(manual.id), Ink.JADE if chosen else Ink.GOLD,
			status, "", "", manual.desc, chosen)
	var handler: Callable = ui.training.cultivate.bind(hero.id, manual.id)
	var btn := button(actions(leaf), "study_" + manual.id, "当前主修" if chosen else "改换主修",
			Callable() if chosen else ui.action(handler), not chosen)
	if not chosen:
		btn.tooltip_text = "改修%s\n%s" % [manual.name, ui.compare.manual(hero, manual.id)]
