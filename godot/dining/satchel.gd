extends "res://dining/surface.gd"
## 队内所有同伴都可参与饮食检定。换页、浏览、返回均不改变行囊份数。

const Stock = preload("res://dining/stock.gd")
const Checks = preload("res://dining/checks.gd")
const Effects = preload("res://dining/effects.gd")
const Benefits = preload("res://core/benefits.gd")
const PANEL = preload("res://dining/scenes/Satchel.tscn")
const CHOICE_TILE = preload("res://dining/scenes/ChoiceTile.tscn")
const GROUP_SIZE := 4
const KEYS := "上下或 Tab 换人　　左右或数字键选物　　回车确认　　Esc 返回"
const PAD := "上下或 LB / RB 换人　　左右选物　　A 确认　　B 返回"

var _view: VBoxContainer
var _people: Array[Button] = []
var _medicines: Array[Button] = []
var _previous: Button
var _next: Button
var _page: Label
var _confirm: Button
var _groups := 1
var _chosen_hero := -1
var _chosen_item := -1


func build() -> void:
	var body := frame("随身药囊", ui.meal.dish.name, "药")
	_view = PANEL.instantiate()
	body.add_child(_view)
	_heroes(ui.meal.team.crew)
	_items(ui.items)
	_confirm = _view.get_node("%Confirm")
	Ink.style_button(_confirm, true)
	_confirm.add_theme_font_size_override("font_size", 20)
	_confirm.pressed.connect(ui.guard(ui.confirm))
	refresh_selection()


func _heroes(crew: Array) -> void:
	_groups = ceili(float(crew.size()) / GROUP_SIZE)
	_page = _view.get_node("%Page")
	_page.visible = _groups > 1
	_previous = _page_button("%Previous", -1)
	_next = _page_button("%Next", 1)
	var row: HBoxContainer = _view.get_node("%Crew")
	for i in crew.size():
		var actor: Dictionary = crew[i]
		var tile := _tile(row, "actor_" + actor.id, ui.select_actor.bind(i))
		_fill(tile, host.portrait(actor), actor.name, Ink.TEXT)
		_people.append(tile)


func _page_button(path: String, change: int) -> Button:
	var button: Button = _view.get_node(path)
	button.visible = _groups > 1
	Ink.style_button(button, false)
	button.pressed.connect(ui.guard(ui.change_group.bind(change)))
	return button


func group_target(delta: int) -> int:
	if _groups == 1:
		return ui.selected_actor
	var group := floori(float(ui.selected_actor) / GROUP_SIZE)
	var slot: int = ui.selected_actor % GROUP_SIZE
	return mini(posmod(group + delta, _groups) * GROUP_SIZE + slot, _people.size() - 1)


func _items(entries: Array) -> void:
	var row: HBoxContainer = _view.get_node("%Supplies")
	for i in entries.size():
		var item: Dictionary = entries[i]
		var tile := _tile(row, "stock_" + item.id, ui.select_item.bind(i))
		_fill(tile, host.icon_for(item.id), item.name, TIER_COLOR.get(item.tier, Ink.TEXT))
		tile.tooltip_text = item.desc
		_medicines.append(tile)


func _tile(row: HBoxContainer, id: String, action: Callable) -> Button:
	var button: Button = CHOICE_TILE.instantiate()
	button.name = id
	Ink.style_button(button, false)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(ui.guard(action))
	row.add_child(button)
	return button


func _fill(tile: Button, texture: Texture2D, title: String, tint: Color) -> void:
	var image: TextureRect = tile.get_node("%Symbol")
	image.texture = texture
	var heading: Label = tile.get_node("%Heading")
	heading.text = title
	heading.add_theme_color_override("font_color", tint)


## 所有按钮只在打开药囊时创建一次。切人、换物与输入设备变化时保留原热区。
func refresh_selection() -> void:
	_refresh_crew()
	_refresh_items()
	_choices()
	_hints()


func _refresh_crew() -> void:
	var group := floori(float(ui.selected_actor) / GROUP_SIZE)
	_previous.text = "LT 上一组" if ui.gamepad else "上一组"
	_next.text = "RT 下一组" if ui.gamepad else "下一组"
	_page.text = "%d / %d" % [group + 1, _groups]
	var item: Dictionary = ui.items[ui.selected_item]
	var available: bool = ui.meal.accepts(item.id)
	for i in _people.size():
		var tile := _people[i]
		tile.visible = floori(float(i) / GROUP_SIZE) == group
		var actor: Dictionary = ui.meal.team.crew[i]
		var active: bool = i == ui.selected_actor
		if active or i == _chosen_hero:
			indicate(tile, active)
			tile.get_node("%Heading").add_theme_color_override("font_color", Ink.GOLD if active else Ink.TEXT)
		if not tile.visible:
			continue
		var attributes := "毒术 %d　悟性 %d" % [actor.poison, actor.insight]
		var caption: Label = tile.get_node("%Caption")
		if available:
			var score := Checks.skill_score(actor, item, db.DINING.checks)
			caption.text = "毒术 %d　隐蔽 %d" % [actor.poison, score]
			tile.tooltip_text = "%s　隐蔽度 %d" % [attributes, score]
		else:
			caption.text = attributes
			tile.tooltip_text = attributes
	_chosen_hero = ui.selected_actor


func _refresh_items() -> void:
	for i in _medicines.size():
		var tile := _medicines[i]
		var item: Dictionary = ui.items[i]
		var active: bool = i == ui.selected_item
		if active or i == _chosen_item:
			indicate(tile, active)
		var available: bool = ui.meal.accepts(item.id)
		var order := "" if ui.gamepad else "%d　" % [i + 1]
		var text := "%s余 %d 份" % [order, Stock.count(state, item.id)]
		var caption: Label = tile.get_node("%Caption")
		caption.text = text if available else text + " · 不合用"
		caption.add_theme_color_override("font_color", Ink.JADE if available else Ink.MUTED)
		tile.get_node("%Symbol").modulate.a = 1.0 if available else 0.52
	_chosen_item = ui.selected_item


func _hints() -> void:
	if ui.confirming:
		controls("返回", "再次确认用尽　　可换人换物　　Esc 撤销", "A 确认用尽　　可换人换物　　B 撤销")
		return
	var keys := KEYS
	var pad := PAD
	if _groups > 1:
		keys += "　　PgUp / PgDn 换组"
		pad += "　　LT / RT 换组"
	controls("返回", keys, pad)


func _choices() -> void:
	var actor: Dictionary = ui.meal.team.crew[ui.selected_actor]
	var item: Dictionary = ui.items[ui.selected_item]
	var ready: bool = ui.meal.accepts(item.id)
	var pair := "%s　·　%s" % [actor.name, item.name]
	indicate(_confirm, ui.confirming, true)
	_confirm.disabled = not ready
	_confirm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW
	if not ready:
		write(_view, "Pairing", pair, Ink.GOLD)
		write(_view, "Effect", "这份药在此处不合用，请另选一份。")
		write(_view, "Decision", "仍收在囊中，未曾耗用。", Ink.MUTED)
		_confirm.text = "此处不合用"
		return
	var dish: Dictionary = ui.meal.dish
	var score := Checks.skill_score(actor, item, db.DINING.checks)
	write(_view, "Pairing", "%s　　毒术 %d　悟性 %d　隐蔽度 %d" % [
			pair, actor.poison, actor.insight, score], Ink.GOLD)
	# 偏院仅影响巡哨。只有确实对应交锋的饮食才预览临阵效果。
	var preview: String = dish.get("counterPreview", "")
	if preview.is_empty():
		preview = _summary(Effects.scaled(item, actor.poison, db.DINING.checks))
	write(_view, "Effect", preview, Ink.JADE)
	var left := Stock.count(state, item.id)
	var risk: String = dish.get("counterRisk", "若对手识破，将抢得先机。")
	var limited: String = ui.meal.supplies.last_notice(state, item)
	var spend := "用后余 %d 份，失手也会耗用。" % maxi(0, left - 1)
	if not limited.is_empty():
		spend = limited + "失手也会用尽。"
	write(_view, "Decision", spend + risk, Ink.GOLD if left == 1 else Ink.TEXT)
	var action := "用掉最后一份" if left == 1 else "确定使用一份"
	if ui.confirming:
		action = "确认用尽"
	_confirm.text = ("A　" if ui.gamepad else "") + action


static func _summary(effect: Dictionary) -> String:
	var parts := PackedStringArray(["%s %d 轮" % [effect.name, effect.durationTurns]])
	if effect.has("speedDelta"):
		parts.append("轻功 %+d" % effect.speedDelta)
	if effect.has("startQiSet"):
		parts.append("起手 %d 气" % effect.startQiSet)
	if effect.has("startQiDelta"):
		parts.append("起手 %+d 气" % effect.startQiDelta)
	if effect.has("qiGainDelta"):
		parts.append("回气 %+d" % effect.qiGainDelta)
	if effect.has("dmgDealPct"):
		parts.append("外功 " + Benefits.percent(effect.dmgDealPct))
	if effect.has("dmgTakenPct"):
		parts.append("受击 +" + Benefits.percent(effect.dmgTakenPct))
	if effect.has("hpLossPct"):
		parts.append("初始气血 -" + Benefits.percent(effect.hpLossPct))
	if effect.has("defenseMultiplier"):
		parts.append("外防 -" + Benefits.percent(1.0 - effect.defenseMultiplier))
	if effect.has("healMultiplier"):
		parts.append("受疗 -" + Benefits.percent(1.0 - effect.healMultiplier))
	if effect.has("tickDamage"):
		parts.append("每轮 -%d 气血" % effect.tickDamage)
	return "　".join(parts)
