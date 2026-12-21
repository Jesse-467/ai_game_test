extends "res://menus/views/widgets.gd"
## 一般证物只供回看。可开启的密信与锦囊先向剧情层核对，再把控制权交回剧情。

const Evidence = preload("res://story/evidence.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const PLATE = preload("res://menus/scenes/CasebookPlate.tscn")


func build() -> void:
	var items: Array[Dictionary] = Evidence.collect(state)
	text_line(side, "在手线索　·　%d 件" % items.size(), 20, Ink.GOLD)
	if items.is_empty():
		body_text(list, "尚未取得证物。走访知情人、查看沿路物件，物证与证词会记在这里。", 19)
		return
	items.reverse()
	var selected: Dictionary = items[0]
	for item in items:
		if item.id == ui.evidence_id:
			selected = item
			break
	ui.evidence_id = selected.id
	_index(items, selected.id)
	_detail(selected)
	if host.can_open_evidence(selected.id):
		_opening(selected)
	else:
		foot("举证时从对话中的证物袋出示。可开启的物件会在右页显示相应动作。")


func _picture(item: Dictionary) -> Texture2D:
	var fallback: String = item.get("icon_id", item.id)
	if host.has_method("evidence_icon"):
		return host.evidence_icon(item.get("evidence_id", item.id), fallback)
	return host.icon_for(fallback)


## 方向键向右时先核对左册当前这一项，永远不把另一件物证的动作交给玩家。
func move_across(key: Key, focus: PageFocus) -> bool:
	var target := focus.current_name()
	if key == KEY_RIGHT and target.is_empty() and not ui.evidence_id.is_empty():
		# 鼠标刚刚选定过一条时，没有原生焦点。仍可直接切到这条物证的拆阅按钮。
		if focus.restore(ui, "open_" + ui.evidence_id) == null:
			focus.restore(ui, "clue_" + ui.evidence_id)
		return true
	if key == KEY_RIGHT and target.begins_with("clue_"):
		var id := target.trim_prefix("clue_")
		if id != ui.evidence_id:
			ui.examine(id)
		else:
			focus.restore(ui, "open_" + id)
		return true
	if key == KEY_LEFT and target == "open_" + ui.evidence_id:
		focus.restore(ui, "clue_" + ui.evidence_id)
		return true
	return false


func _index(items: Array[Dictionary], current: String) -> void:
	var stack := index_roll()
	for entry in items:
		var icon := _picture(entry)
		var button_node := tile(stack, "clue_" + entry.id, entry.name, entry.source, "", icon,
				ui.examine.bind(entry.id), current == entry.id)
		var title: Label = button_node.get_node("%Title")
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.max_lines_visible = 2
		title.clip_text = false
		var caption: Label = button_node.get_node("%Caption")
		button_node.custom_minimum_size.y = maxf(button_node.custom_minimum_size.y,
				title.get_line_height() * 2 + caption.get_line_height() + 22)
		button_node.tooltip_text = entry.name + "　·　" + entry.source


func _detail(item: Dictionary) -> void:
	var plate: PanelContainer = PLATE.instantiate()
	plate.add_theme_stylebox_override("panel", Ink.box(Color("0c1e29a0"), Ink.LINE, 1, 10))
	list.add_child(plate)
	var origin := _origin(item.id)
	image(plate, "Landscape", host.painting(origin.get("scene", "oil_lamp"), true))
	image(plate, "Keepsake", _picture(item))
	var date: String = ui.atlas.era(origin.get("season", ""))
	var source: String = item.source if date.is_empty() else "%s　·　%s" % [date, item.source]
	var record := card(list, item.name, null, Ink.GOLD, "物证与证词", source, "", item.desc)
	write(record, "Heading", item.name, Ink.GOLD).add_theme_font_size_override("font_size", 26)
	write(record, "Description", item.desc).add_theme_font_size_override("font_size", 20)
	card(list, "随行札记", null, Ink.JADE, "", "", "", item.hint, true)


## 只给已由 Evidence.collect 交来的实物配图，过幕后沿用取得时的时节与现场。
func _origin(id: String) -> Dictionary:
	for season in db.ARCHIVE_ART:
		for entry in db.ARCHIVE_ART[season]:
			if id in entry.get("proof", []):
				return {"season": season, "scene": entry.scene}
	return {}


## 札记过长时允许右页独立卷动。拆阅动作始终留在卷底，与当前所选物件成对出现。
func _opening(item: Dictionary) -> void:
	var captions := {"ev_t2_guojia_bag":"拆开锦囊", "ev_t2_bronze_dispatch":"破译急令"}
	var caption: String = captions.get(item.id, "打开查看")
	text_line(tray, item.name, 19, Ink.GOLD, RIGHT, true)
	button(tray, "open_" + item.id, caption, ui.evidence_action(item.id), true, 20)
	foot("在左册选定本件，按 → 移到拆阅处，按 ← 返回。回车确认。")
