extends "res://dining/surface.gd"
## 队内所有同伴都可参与饮食检定。换页、浏览、返回均不改变行囊份数。

const Stock = preload("res://dining/stock.gd")
const Checks = preload("res://dining/checks.gd")
const Effects = preload("res://dining/effects.gd")
const Benefits = preload("res://core/benefits.gd")
const PANEL = preload("res://dining/scenes/Satchel.tscn")
const CHOICE_TILE = preload("res://dining/scenes/ChoiceTile.tscn")
const GROUP_SIZE := 4

var _view: VBoxContainer


func build() -> void:
	var hint := "上下或 Tab 换人　　左右或数字键选物　　回车确认　　Esc 返回"
	var body := frame("随身药囊", ui.meal.dish.name, "药", hint)
	_view = PANEL.instantiate()
	body.add_child(_view)
	_heroes(ui.meal.team.crew)
	_items(ui.items)
	_choices()


func _heroes(crew: Array) -> void:
	var pages := ceili(float(crew.size()) / GROUP_SIZE)
	var index := floori(float(ui.selected_actor) / GROUP_SIZE)
	var first := index * GROUP_SIZE
	var indicator: Label = _view.get_node("%Page")
	indicator.text = "%d / %d" % [index + 1, pages]
	indicator.visible = pages > 1
	_page_button("%Previous", posmod(index - 1, pages) * GROUP_SIZE, pages > 1)
	_page_button("%Next", posmod(index + 1, pages) * GROUP_SIZE, pages > 1)
	var row: HBoxContainer = _view.get_node("%Crew")
	for i in range(first, mini(crew.size(), first + GROUP_SIZE)):
		var actor: Dictionary = crew[i]
		var active: bool = i == ui.selected_actor
		var tile := _tile(row, "actor_" + actor.id, ui.select_actor.bind(i), active)
		_fill(tile, host.portrait(actor), actor.name, "毒术 %d　悟性 %d" % [actor.poison, actor.insight],
				Ink.GOLD if active else Ink.TEXT)


func _page_button(path: String, target: int, enabled: bool) -> void:
	var button: Button = _view.get_node(path)
	button.visible = enabled
	if enabled:
		Ink.style_button(button, false)
		button.pressed.connect(ui.guard(ui.select_actor.bind(target)))


func _items(entries: Array) -> void:
	var row: HBoxContainer = _view.get_node("%Supplies")
	for i in entries.size():
		var item: Dictionary = entries[i]
		var active: bool = i == ui.selected_item
		var tile := _tile(row, "stock_" + item.id, ui.select_item.bind(i), active)
		var detail := "%d　·　余 %d 份" % [i + 1, Stock.count(state, item.id)]
		_fill(tile, host.icon_for(item.id), item.name, detail, TIER_COLOR.get(item.tier, Ink.TEXT))
		tile.tooltip_text = item.desc


func _tile(row: HBoxContainer, id: String, action: Callable, active: bool) -> Button:
	var button: Button = CHOICE_TILE.instantiate()
	button.name = id
	Ink.style_button(button, active)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(ui.guard(action))
	row.add_child(button)
	return button


func _fill(tile: Button, texture: Texture2D, title: String, caption: String, tint: Color) -> void:
	var image: TextureRect = tile.get_node("%Symbol")
	image.texture = texture
	var heading: Label = tile.get_node("%Heading")
	heading.text = title
	heading.add_theme_color_override("font_color", tint)
	var note: Label = tile.get_node("%Caption")
	note.text = caption


func _choices() -> void:
	var actor: Dictionary = ui.meal.team.crew[ui.selected_actor]
	var item: Dictionary = ui.items[ui.selected_item]
	var dish: Dictionary = ui.meal.dish
	var score := Checks.skill_score(actor, item, db.DINING.checks)
	# 偏院仅影响巡哨。只有确实对应交锋的饮食才预览临阵效果。
	var preview: String = dish.get("counterPreview", "")
	if preview.is_empty():
		preview = _summary(Effects.scaled(item, actor.poison, db.DINING.checks))
	var summary: Label = _view.get_node("%Effect")
	summary.text = "隐蔽度 %d　%s" % [score, preview]
	var note: Label = _view.get_node("%Decision")
	var left := Stock.count(state, item.id)
	var risk: String = dish.get("counterRisk", "若对手识破，将抢得先机。")
	var limited: String = ui.meal.supplies.last_notice(state, item)
	if limited.is_empty():
		note.text = "%s用去一份后余 %d 份。%s" % [actor.name, maxi(0, left - 1), risk]
	else:
		note.text = limited + "失手也会用尽。" + risk
		note.add_theme_color_override("font_color", Ink.GOLD)
	var ready: bool = ui.meal.accepts(item.id)
	if not ready:
		note.text = "此物在这里派不上用场，请另选一份。"
		note.add_theme_color_override("font_color", Ink.GOLD)
	var btn: Button = _view.get_node("%Confirm")
	Ink.style_button(btn, true)
	btn.add_theme_font_size_override("font_size", 20)
	if left == 1 and ready:
		btn.text = "用掉最后一份"
	btn.disabled = not ready
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW
	btn.pressed.connect(ui.guard(ui.confirm))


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
