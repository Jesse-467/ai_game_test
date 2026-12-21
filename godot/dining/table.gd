extends "res://dining/surface.gd"
## 饮食与查验共用同一份静态布局。费用和份数始终可见，判断区域只展示玩家已经得到的结论。

const Checks = preload("res://dining/checks.gd")
const Stock = preload("res://dining/stock.gd")
const MEAL = preload("res://dining/scenes/Meal.tscn")
const TITLES := {
	"consume": "饮用 / 食用", "inspect_poison": "暗中验毒", "apply_poison": "暗中下毒",
	"feign": "佯装饮尽", "refuse": "婉拒不饮", "overturn": "掀翻粥锅", "cancel": "暂且离开"
}

var _view: VBoxContainer


func build() -> void:
	var meal = ui.meal
	var dish: Dictionary = meal.dish
	var hint := "1、2、3 直接选择　　方向键或 Tab 移动　　回车确认　　Esc 暂离"
	var body := frame(dish.name, dish.source, "食", hint)
	_view = MEAL.instantiate()
	body.add_child(_view)
	_illustrate(dish)
	_heading("Terms", _terms(dish), Ink.GOLD)
	_view.get_node("%Encounter").visible = not meal.inspected
	_view.get_node("%Verdict").visible = meal.inspected
	if meal.inspected:
		_finding(dish)
	else:
		write(_view, "SceneText", dish.scene)
		write(_view, "Remark", "眼前这份饮食，要如何处置？" if meal.note.is_empty() else meal.note)
	if not meal.supply_note.is_empty():
		write(_view, "Advice" if meal.inspected else "Remark", meal.supply_note, Ink.GOLD)
	_abilities(meal.team)
	_commands(dish)


func _illustrate(dish: Dictionary) -> void:
	var backdrop: PanelContainer = _view.get_node("%StillLife")
	backdrop.add_theme_stylebox_override("panel", Ink.box(Ink.DEEP, Ink.LINE, 1, 8))
	image(_view, "Landscape", landscape())
	var plate: PanelContainer = _view.get_node("%IconPlate")
	plate.add_theme_stylebox_override("panel", Ink.box(Color("0e1e26b6"), Ink.GOLD, 1, 12, 7))
	image(_view, "Dish", host.icon_for(dish.get("icon", ui.meal.site)))


func _heading(field: String, text: String, tint: Color) -> void:
	var title := write(_view, field, text, tint)
	title.add_theme_font_override("font", Ink.heading())
	title.add_theme_color_override("font_shadow_color", Color("090e12b0"))
	title.add_theme_constant_override("shadow_offset_y", 2)


func _terms(dish: Dictionary) -> String:
	if dish.has("stock"):
		var amount := Stock.count(state, dish.stock)
		if state.worldFlags.get(dish.get("gift", ""), false):
			return "随身 %d 份　·　效用尚在，仍可留存" % amount
		return "随身 %d 份　·　食用后余 %d 份" % [amount, maxi(0, amount - 1)]
	if dish.has("share") and Stock.count(state, dish.share) >= 2:
		return "与典韦共饮时用去两坛陈留烈酒"
	if dish.has("vendor"):
		var tag: Dictionary = ui.meal.offer()
		if not tag.is_empty():
			return "银钱 %d 文　·　饮用付 %d 文，修为 +%d" % [state.silver, tag.price, tag.expGain]
	return "席间" if not ui.meal.inspected else ""


func _abilities(team: Dictionary) -> void:
	var details := "毒术 %d　医术 %d" % [team.poison, team.medical]
	if not team.tool.is_empty():
		details += "　%s +%d" % [team.tool, team.bonus]
	write(_view, "Power", "验毒力　%d" % team.power, Ink.JADE)
	write(_view, "Training", details, Ink.MUTED)


func _finding(dish: Dictionary) -> void:
	var meal = ui.meal
	var headline := "未察觉异常"
	var stamp := "验"
	var tint := Ink.JADE
	var fill := Color("17362fa3")
	var reason := "细察色泽与气味，暂未发现异样。"
	var advice := "仍由你决定要不要%s。" % dish.verb
	match meal.finding:
		Checks.Finding.REVEALED:
			tint = Color("ff9a82")
			fill = Color("431f20b8")
			headline = "验出毒物  ·  " + dish.challenge.name
			stamp = "毒"
			reason = meal.warning()
			advice = dish.challenge.get("advice", "可佯装饮尽抢得先机，也可婉拒或暗中反制。")
		Checks.Finding.DOUBTFUL:
			tint = Ink.GOLD
			fill = Color("382b18b8")
			headline = "迹象可疑"
			stamp = "疑"
			reason = "似有古怪，尚难辨明。"
			advice = "若心存顾虑，可婉拒这一份。"
		_:
			if not meal.note.is_empty() and meal.note != meal.NO_SIGN:
				advice = meal.note
	var panel: PanelContainer = _view.get_node("%Verdict")
	panel.add_theme_stylebox_override("panel", Ink.box(fill, tint.darkened(0.36), 1, 12))
	var mark: PanelContainer = _view.get_node("%Mark")
	mark.add_theme_stylebox_override("panel", Ink.box(tint.darkened(0.58), tint, 1, 6))
	_heading("Stamp", stamp, Color("fff3cd"))
	_heading("Finding", headline, tint)
	write(_view, "Gain", _insight(), Ink.JADE)
	write(_view, "Details", reason)
	write(_view, "Advice", advice, tint)


func _insight() -> String:
	if ui.meal.learned_now > 0:
		for person in ui.meal.team.crew:
			if person.id == ui.meal.team.expert:
				return "%s　毒术 +%d" % [person.name, ui.meal.learned_now]
	return ""


func _commands(dish: Dictionary) -> void:
	var bar: HBoxContainer = _view.get_node("%Commands")
	var actions: Array = ui.actions()
	for index in actions.size():
		var command: String = actions[index]
		var button_node: Button = bar.get_child(index)
		action_button(button_node, ui.guard(ui.choose.bind(command)), ui.cursor == index, 21)
		button_node.name = command
		button_node.text = "%d　%s" % [index + 1, _caption(command, dish)]


func _caption(command: String, dish: Dictionary) -> String:
	if command == "consume" and ui.meal.finding == Checks.Finding.DOUBTFUL:
		return "仍然食用" if dish.verb == "食用" else "仍然饮下"
	if command == "feign":
		return dish.challenge.get("feign", "佯装喝下，暗泼灰盆")
	if command == "refuse" and dish.verb == "食用":
		return "婉拒不吃"
	return TITLES[command]
