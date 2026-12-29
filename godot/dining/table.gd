extends "res://dining/surface.gd"
## 饮食与查验共用同一份静态布局。费用和份数始终可见，判断区域只展示玩家已经得到的结论。

const Checks = preload("res://dining/checks.gd")
const Stock = preload("res://dining/stock.gd")
const MEAL = preload("res://dining/scenes/Meal.tscn")
const KEYS := "1、2、3 直选　　方向键或 Tab 选择　　回车确认　　Esc 暂离"
const PAD := "方向键或 LB / RB 选择　　A 确认　　B 暂离"
const TITLES := {
	"inspect_poison": "暗中验毒", "apply_poison": "暗中下毒",
	"feign": "佯装饮尽", "refuse": "婉拒不饮", "overturn": "掀翻粥锅", "cancel": "暂且离开"
}

var _view: VBoxContainer
var _buttons: Array[Button] = []
var _talk: Button


func build() -> void:
	var meal = ui.meal
	var dish: Dictionary = meal.dish
	var body := frame(dish.name, dish.source, "食" if dish.verb == "食用" else "饮")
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
		var description: String = db.ITEMS.get(dish.get("stock", ""), {}).get("desc", "可先查验，再决定是否入口。")
		write(_view, "Remark", description if meal.note.is_empty() else meal.note)
	_abilities(meal.team)
	_commands()
	refresh_selection()


func _illustrate(dish: Dictionary) -> void:
	var plate: PanelContainer = _view.get_node("%IconPlate")
	plate.add_theme_stylebox_override("panel", Ink.box(Color("0e1e2668"), Ink.GOLD, 1, 14, 6))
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
		return "与典韦共饮用去两坛陈留烈酒，余 %d 坛" % (Stock.count(state, dish.share) - 2)
	if dish.has("vendor"):
		var tag: Dictionary = ui.meal.offer()
		if not tag.is_empty():
			var after := int(state.silver) - int(tag.price)
			var balance := "饮后余 %d 文" % after if after >= 0 else "尚缺 %d 文" % (-after)
			return "银钱 %d 文　·　每盏 %d 文，%s　·　修为 +%d" % [state.silver, tag.price, balance, tag.expGain]
	return ""


func _abilities(team: Dictionary) -> void:
	var power := "验毒力　%d" % team.power
	if ui.meal.learned_now > 0:
		power = "验毒力　%d → %d" % [ui.meal.inspected_power, team.power]
	var physician: String = "" if team.doctor == team.expert_name else team.doctor
	var details := "%s毒术 %d　%s医术 %d 折 %d" % [
		team.expert_name, team.poison, physician, team.medical, team.medical_points]
	if not team.tool.is_empty():
		details += "　%s +%d" % [team.tool, team.bonus]
	write(_view, "Power", power, Ink.JADE)
	write(_view, "Training", details, Ink.MUTED)


func _finding(dish: Dictionary) -> void:
	var meal = ui.meal
	var headline := "未察觉异常"
	var stamp := "验"
	var tint := Ink.BLUE
	var fill := Color("162e4087")
	var reason := "细察色泽与气味，暂未发现异样。"
	var advice := "是否%s，仍由你拿主意。" % dish.verb
	match meal.finding:
		Checks.Finding.REVEALED:
			tint = Color("ff9a82")
			fill = Color("431f20b8")
			headline = ("先前已验出  ·  " if meal.remembered else "验出毒物  ·  ") + dish.challenge.name
			stamp = "毒"
			reason = meal.warning()
			advice = dish.challenge.get("advice", "可佯装饮尽抢得先机，也可婉拒或暗中反制。")
		Checks.Finding.DOUBTFUL:
			tint = Ink.GOLD
			fill = Color("382b18b8")
			headline = "有疑点，尚未辨明"
			stamp = "疑"
			reason = "仔细一闻，气味似有些古怪。"
			advice = "若心存顾虑，可婉拒这一份，或暂且离开。"
		_:
			if not meal.note.is_empty() and meal.note != meal.NO_SIGN:
				advice = meal.note
	var panel: PanelContainer = _view.get_node("%Verdict")
	panel.add_theme_stylebox_override("panel", Ink.box(fill, tint.darkened(0.36), 1, 12))
	var mark: PanelContainer = _view.get_node("%Mark")
	mark.add_theme_stylebox_override("panel", Ink.box(Color(tint, 0.13), tint, 1, 23))
	_heading("Stamp", stamp, Color("fff3cd"))
	write(_view, "Finding", headline, tint)
	write(_view, "Gain", _insight(), Ink.JADE)
	write(_view, "Details", reason)
	write(_view, "Advice", advice, tint)


func _insight() -> String:
	if ui.meal.learned_now > 0:
		return "%s　毒术 +%d" % [ui.meal.team.expert_name, ui.meal.learned_now]
	return ""


func _commands() -> void:
	var bar: HBoxContainer = _view.get_node("%Commands")
	var actions: Array = ui.actions()
	for index in actions.size():
		var command: String = actions[index]
		var button_node: Button = bar.get_child(index)
		action_button(button_node, ui.guard(ui.choose.bind(command)), ui.cursor == index, 21)
		button_node.name = command
		_buttons.append(button_node)
	if "talk" in ui.meal.options():
		_view.get_node("%Conversation").show()
		_talk = _view.get_node("%Talk")
		action_button(_talk, ui.guard(ui.choose.bind("talk")), false, 18)


func refresh_selection() -> void:
	var message: String = ui.meal.supply_note
	if ui.confirming:
		message = "这一味仍有疑点。若执意入口，请再确认一次。"
		controls("暂离", "回车或再点同一项确认　　Esc 撤销", "A 确认入口　　B 撤销")
	else:
		controls("暂离", KEYS, PAD)
	write(_view, "Notice", message, Ink.GOLD)
	var actions: Array = ui.actions()
	if _talk:
		_talk.text = "搁盏叙话    X" if ui.gamepad else "搁盏叙话    F"
		indicate(_talk, ui.cursor == actions.size())
	for index in _buttons.size():
		var button_node := _buttons[index]
		var label := _caption(actions[index], ui.meal.dish)
		button_node.text = label if ui.gamepad else "%d　%s" % [index + 1, label]
		indicate(button_node, index == ui.cursor, ui.confirming)


func _caption(command: String, dish: Dictionary) -> String:
	if command == "consume":
		if ui.meal.finding == Checks.Finding.DOUBTFUL:
			return ("确认" if ui.confirming else "仍然") + ("食用" if dish.verb == "食用" else "饮下")
		return dish.verb
	if command == "feign":
		return dish.challenge.get("feign", "佯装喝下，暗泼灰盆")
	if command == "refuse" and ui.meal.finding == Checks.Finding.REVEALED and dish.challenge.has("overturnFlag"):
		return "只放下自己的碗"
	if command == "refuse" and dish.verb == "食用":
		return "婉拒不吃"
	return TITLES[command]
