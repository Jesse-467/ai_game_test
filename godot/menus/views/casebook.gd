extends "res://menus/views/widgets.gd"
## 一般证物只供回看。可开启的密信与锦囊先向剧情层核对，再把控制权交回剧情。

const Index = preload("res://menus/domain/evidence_index.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const Reader = preload("res://menus/views/chronicle_reader.gd")
const PLATE = preload("res://menus/scenes/CasebookPlate.tscn")
const CATALOG = preload("res://menus/scenes/CasebookIndex.tscn")
const DESK = preload("res://menus/scenes/CasebookDesk.tscn")
const COMMANDS = preload("res://menus/scenes/CasebookActions.tscn")
const VERBS := {"ev_t2_guojia_bag": "拆开锦囊", "ev_t2_bronze_dispatch": "破译急令"}

var _catalog: Index
var _reading: Dictionary
var _kept: Dictionary


func build() -> void:
	_catalog = Index.new(db, state, host.can_open_evidence)
	if not _catalog.available(ui.evidence_filter):
		ui.evidence_filter = Index.ALL
	_reading = _catalog.selection(ui.evidence_filter, ui.evidence_id)
	_kept = _catalog.records.get(ui.pinned_evidence, {})
	if _reading.is_empty():
		body_text(list, "尚未取得证物。走访知情人、查看沿路物件，物证与证词会记在这里。", 19)
		return
	ui.evidence_id = _reading.id
	_index()
	_desk()
	_commands()


func set_gamepad(enabled: bool) -> void:
	if _reading.is_empty():
		return
	if _reading.openable:
		foot("按右移到拆阅处，按左返回，按 A 确认。" if enabled else "按 → 移到拆阅处，按 ← 返回，回车确认。")
	elif not _kept.is_empty():
		foot("从左册另选一件，与留在案头的证物对读。收起对读后仍可翻阅。")
	elif _catalog.records.size() > 1:
		foot("可将一件证物留在案头，与另一件对照。要当堂举证，请在对话中出示。")
	else:
		foot("物证与证词按取得先后入袋。要当堂举证，请在对话中出示。")


func _picture(item: Dictionary) -> Texture2D:
	var fallback: String = item.get("icon_id", item.id)
	if host.has_method("evidence_icon"):
		return host.evidence_icon(item.get("evidence_id", item.id), fallback)
	return host.icon_for(fallback)


## 方向键向右时先核对左册当前这一项，永远不把另一件物证的动作交给玩家。
func move_across(key: Key, focus: PageFocus) -> bool:
	if _reading.is_empty():
		return false
	var target := focus.current_name()
	var first_action := ("open_" if _reading.openable else "pair_") + String(_reading.id)
	if key == KEY_RIGHT and (target.is_empty() or target.begins_with("clue_")):
		var id := target.trim_prefix("clue_") if not target.is_empty() else String(_reading.id)
		if id != _reading.id:
			ui.examine(id)
		elif focus.restore(ui, first_action) == null:
			focus.restore(ui, "clue_" + id)
		return true
	if key == KEY_LEFT and target == first_action:
		focus.restore(ui, "clue_" + _reading.id)
		return true
	if target.begins_with("open_") or target.begins_with("pair_"):
		return Reader.scroll(sheet.get_node("%Scroll"), key)
	return false


func _index() -> void:
	var book: VBoxContainer = CATALOG.instantiate()
	side.add_child(book)
	var items := _catalog.entries(ui.evidence_filter)
	write(book, "Records", "在手线索　·　%d 件" % _catalog.records.size(), Ink.GOLD)
	var filters: HBoxContainer = book.get_node("%Filters")
	var visible_count := 0
	for chip: Button in filters.get_children():
		var key := String(chip.name)
		chip.visible = _catalog.available(key)
		if chip.visible:
			visible_count += 1
			chip.text = "%s %d" % [chip.text, _catalog.count(key)]
			chip.name = "evidence_filter_" + key
			action_button(chip, ui.filter_evidence.bind(key), key == ui.evidence_filter, 16)
	filters.visible = visible_count > 1
	var roll: ScrollContainer = book.get_node("%Clues")
	ui.scroller = roll
	var stack: VBoxContainer = roll.get_node("%Entries")
	for entry in items:
		var icon := _picture(entry)
		var badge := "可拆" if entry.openable else ("留案" if entry.id == ui.pinned_evidence else "")
		var button_node := tile(stack, "clue_" + entry.id, entry.name, entry.source, badge, icon,
				ui.examine.bind(entry.id), _reading.id == entry.id)
		var title: Label = button_node.get_node("%Title")
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.max_lines_visible = 2
		title.clip_text = false
		var caption: Label = button_node.get_node("%Caption")
		button_node.custom_minimum_size.y = maxf(button_node.custom_minimum_size.y,
				title.get_line_height() * 2 + caption.get_line_height() + 22)
		button_node.tooltip_text = entry.name + "　·　" + entry.source
		if _reading.id == entry.id:
			roll.ensure_control_visible.call_deferred(button_node)


func _desk() -> void:
	var desk: HBoxContainer = DESK.instantiate()
	list.add_child(desk)
	var kept: VBoxContainer = desk.get_node("%Kept")
	var reading: VBoxContainer = desk.get_node("%Reading")
	var comparing: bool = not _kept.is_empty() and _kept.id != _reading.id
	kept.visible = comparing
	if comparing:
		_detail(kept, _kept, "留在案上", true)
	_detail(reading, _reading, "眼前所读" if comparing else "物证与证词", comparing)


func _detail(column: VBoxContainer, item: Dictionary, caption: String, paired: bool) -> void:
	var plate: PanelContainer = PLATE.instantiate()
	plate.add_theme_stylebox_override("panel", Ink.box(Color("0c1e29a0"), Ink.LINE, 1, 10))
	column.add_child(plate)
	image(plate, "Landscape", host.painting(item.scene, true))
	var icon := image(plate, "Keepsake", _picture(item))
	if paired:
		plate.custom_minimum_size.y = 126
		icon.custom_minimum_size = Vector2(178, 116)
	var date: String = ui.atlas.era(item.season)
	var source: String = item.source if date.is_empty() else "%s　·　%s" % [date, item.source]
	var record := card(column, item.name, null, Ink.GOLD, caption, source, "", item.desc)
	write(record, "Heading", item.name, Ink.GOLD).add_theme_font_size_override("font_size", 22 if paired else 26)
	write(record, "Description", item.desc).add_theme_font_size_override("font_size", 18 if paired else 20)
	if not item.hint.is_empty():
		card(column, "随行札记", null, Ink.JADE, "", "", "", item.hint, true)


## 札记过长时允许右页独立卷动。拆阅动作始终留在卷底，与当前所选物件成对出现。
func _commands() -> void:
	if not _reading.openable and _catalog.records.size() < 2:
		return
	var bar: HBoxContainer = COMMANDS.instantiate()
	tray.add_child(bar)
	var item_id: String = _reading.id
	var selection := "正读　" + String(_reading.name)
	if not _kept.is_empty() and _kept.id == item_id:
		selection = "已留案上　" + String(_reading.name)
	write(bar, "Selection", selection, Ink.GOLD)
	var unseal: Button = bar.get_node("%Open")
	unseal.visible = _reading.openable
	if unseal.visible:
		unseal.name = "open_" + item_id
		unseal.text = VERBS.get(item_id, "打开查看")
		action_button(unseal, ui.evidence_action(item_id), true, 19)
	var pair: Button = bar.get_node("%Pair")
	pair.visible = _catalog.records.size() > 1
	if pair.visible:
		pair.name = "pair_" + item_id
		pair.text = "留案对读" if _kept.is_empty() else "收起对读"
		action_button(pair, ui.pin_evidence.bind(item_id), not _kept.is_empty(), 18)
