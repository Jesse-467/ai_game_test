extends "res://menus/views/folio.gd"
## 地名牌和左册共用同一条出行命令。画卷展示时节内已经得知的去处，旧地仅记足迹。

const Road = preload("res://menus/views/road.gd")
const MapSeal = preload("res://menus/views/map_seal.gd")
const QuestCopy = preload("res://ui/quest_copy.gd")
const Lineup = preload("res://menus/domain/lineup.gd")
const LEAF = preload("res://menus/scenes/TravelScroll.tscn")
const SEAL_SCENE = preload("res://menus/scenes/MapSeal.tscn")
const STOPS := {"map": "当季驿路", "cultivation": "武学行囊", "chronicle": "山河志"}

var _road: Road
var _leaf: VBoxContainer
var _progress: ProgressBar
var _controls: Array[Button] = []
var _labels: Dictionary = {}
var _home: String
var _quest := ""
var _restriction := ""
var _reachable: Array[String] = []
var _past_visits := {}
var _remembered := ""
var _previews := {}
var _hovered: Button
var _focused: Button
var _departing := false


func build() -> void:
	_home = state.currentMapId
	_quest = host.quest_text()
	frame("九州行脚图", "行", "")
	tabs(STOPS, "map")
	_leaf = LEAF.instantiate()
	sheet.get_node("%Content").add_child(_leaf)
	_road = _leaf.get_node("%Road")
	_progress = _leaf.get_node("%Travel")
	_leaf.get_node("%Place").add_theme_font_override("font", Ink.heading())
	_progress.add_theme_stylebox_override("background", Ink.box(Color("0f2329a3"), Color.TRANSPARENT, 0, 3))
	_progress.add_theme_stylebox_override("fill", Ink.box(Ink.JADE, Color.TRANSPARENT, 0, 3))
	var places: Array[String] = ui.atlas.stops(state)
	for id in places:
		if ui.atlas.can_travel(state, id):
			_reachable.append(id)
	_road.configure(host, _home, places, _reachable)
	_ledger(places)
	# 名签在圆点上层，鼠标与左册绑定相同命令。键盘只在驿路簿里选一次目的地。
	for point in [true, false]:
		for id in places:
			_pin(id, point)
	_preview("")
	_party()
	seal_page()


func set_gamepad(enabled: bool) -> void:
	super.set_gamepad(enabled)
	var plan := QuestCopy.for_display(_quest, enabled, true).replace("\n", "　·　")
	write(sheet, "Subtitle", plan if not plan.is_empty() else "只在州郡间赶路，途中不改时节。", Ink.TEXT)
	if _departing:
		sheet.get_node("%Close").text = "勒马　B" if enabled else "勒马　Esc"
		foot("驿马在途，按 B 取消行程。" if enabled else "驿马在途，按 Esc 或 M 取消行程。")
	elif not _reachable.is_empty():
		foot("用方向键选择驿站，按 A 启程，途中按 B 取消。" if enabled else
				"点地名、驿路圆点或驿路簿启程。途中按 Esc 或 M 取消。")
	elif not _restriction.is_empty():
		foot(_restriction, Ink.GOLD)
	else:
		foot("眼下尚无可往的驿站，留在此处看看吧。")


func _region(id: String) -> String:
	return Regions.display_region(db.MAPS[id], state)


func _description(id: String) -> String:
	return Regions.display_description(db.MAPS[id], state)


func _ledger(places: Array[String]) -> void:
	var header := row(side)
	text_line(header, "驿路簿", 24, Ink.GOLD)
	text_line(header, "可往 %d 处" % _reachable.size(), 16, Ink.JADE, RIGHT, true)
	var routes := index_roll()
	for id in places:
		var allowed := id in _reachable
		var status := "此地" if id == _home else ("可往" if allowed else "暂闭")
		var note := _description(id) if id == _home else _arrival_word(id)
		if id != _home and not allowed:
			note = ui.atlas.restricted_reason(state, id)
			if _restriction.is_empty():
				_restriction = note
		var b := tile(routes, "travel_" + id, _region(id), note, status, null,
				ui.ride_action(id), id == _home)
		if not allowed and id != _home:
			# 封路条目不进键盘焦点，事由直接印在簿上，不能只靠鼠标悬停查看。
			var caption: Label = b.get_node("%Caption")
			caption.clip_text = false
			caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			caption.max_lines_visible = 3
			b.custom_minimum_size.y = maxf(b.custom_minimum_size.y,
					b.get_node("%Title").get_line_height() + caption.get_line_height() * 3 + 24)
			b.get_node("%Tag").add_theme_color_override("font_color", Ink.RED)
		_wire(b, id, allowed)
	_past(routes)


func _arrival_word(id: String) -> String:
	return "重游旧地" if ui.atlas.recorded(state, id, state.currentSeason) else "本季初访"


func _past(parent: VBoxContainer) -> void:
	var history: Array[String] = ui.atlas.past(state)
	if history.is_empty():
		return
	text_line(parent, "往日足迹", 19, Ink.GOLD)
	for id in history:
		var season: String = ui.atlas.last_visit(state, id)
		_past_visits[id] = season
		var entry := button(parent, "remember_" + id, _region(id), _review.bind(id))
		entry.tooltip_text = ui.atlas.era(season) + "　·　翻阅旧地见闻"
		_wire(entry, id, true)


func _review(id: String) -> void:
	if _departing or ui.riding or not _past_visits.has(id):
		return
	_remembered = "" if _remembered == id else id
	_preview(_remembered)


## 控件的定位点取自画卷内的归一化坐标。实际热区、字体与伸缩由 MapSeal.tscn 负责。
func _pin(id: String, point: bool) -> void:
	if _road.marker(id).is_empty():
		return
	var b: MapSeal = SEAL_SCENE.instantiate()
	_road.add_child(b)
	action_button(b, ui.ride_action(id))
	b.name = ("spot_" if point else "pin_") + id
	b.set_meta("skip_keys", true)
	var region := _region(id)
	var name := region.get_slice("·", 1) if region.contains("·") else region
	var allowed := id in _reachable
	var status := "此地" if id == _home else ("" if allowed else "暂闭")
	var tint := Color("a4ffd9") if id == _home else (Color("ffeba5") if allowed else Color("d2c9bd"))
	b.locate(_road.anchor(id, not point), point, name, status, tint)
	b.tooltip_text = ("策马前往　" if allowed else "此地　") + region
	_wire(b, id, allowed)


func _wire(control: Button, id: String, allowed: bool) -> void:
	_controls.append(control)
	_labels[control] = id
	control.disabled = not allowed
	if not allowed:
		control.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if id != _home and not allowed:
		control.tooltip_text = ui.atlas.restricted_reason(state, id)
	control.mouse_entered.connect(_target.bind(control, true, true))
	control.mouse_exited.connect(_target.bind(control, true, false))
	control.focus_entered.connect(_target.bind(control, false, true))
	control.focus_exited.connect(_target.bind(control, false, false))


## 键盘翻卷时，卷内滚动也会产生鼠标进入信号。仅移动指针或先前控件失焦后才转交预览。
func _target(control: Button, mouse: bool, entered: bool) -> void:
	if _departing or not is_instance_valid(sheet) or not sheet.is_visible_in_tree():
		return
	if mouse:
		if not entered and _hovered != control:
			return
		_hovered = control if entered else null
	else:
		if not entered and _focused != control:
			return
		_focused = control if entered else null
	var target := _focused if _focused != null else _hovered
	_preview(_labels[target] if target else _remembered)


func _preview(id: String) -> void:
	if ui.riding:
		return
	var key := _home if id.is_empty() else id
	var allowed := key in _reachable
	_road.preview(key if allowed else "")
	var season: String = _past_visits.get(key, state.currentSeason)
	var note := _description(key)
	var status := "此地"
	var color := Ink.JADE
	if _past_visits.has(key):
		var recalled := {"currentSeason": season, "worldFlags": state.worldFlags}
		note = Regions.display_description(db.MAPS[key], recalled)
		status = ui.atlas.era(season) + "　·　往日足迹，仅供回看"
		color = Ink.MUTED
	elif allowed:
		status = "可往　·　" + _arrival_word(key)
		color = Ink.GOLD
	elif key != _home:
		status = "暂闭"
		note = ui.atlas.restricted_reason(state, key)
		color = Ink.RED
	_describe(key, season, status, note, color)
	for b in _controls:
		b.modulate = Color.WHITE if id.is_empty() or _labels[b] == id else Color("bdccc8")


func _describe(id: String, season: String, status: String, note: String, tint: Color) -> void:
	write(_leaf, "Place", _region(id), tint)
	write(_leaf, "Pass", status, tint)
	write(_leaf, "Caption", note)
	# 仅在确实到过该地的时节取画。未踏足的新据点不偷看场景和证物。
	if not _previews.has(id):
		_previews[id] = null
		if ui.atlas.recorded(state, id, season):
			for entry in db.ARCHIVE_ART.get(season, []):
				if entry.get("map", "") == id:
					_previews[id] = host.painting(entry.scene)
					break
	image(_leaf, "Vignette", _previews[id])


func _party() -> void:
	var fighters := Lineup.fighters(state)
	text_line(side, "上阵 %d 人　·　同行 %d 人" % [fighters.size(), state.party.size()], 17, Ink.JADE, CENTER)
	var portraits := row(side, 5)
	for actor in fighters:
		var face := Ink.art(host.portrait(actor))
		face.custom_minimum_size = Vector2(40, 48)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portraits.add_child(face)


func depart(from_id: String, target_id: String) -> bool:
	if not _road.begin(target_id):
		return false
	# 禁用当前地名可能同步触发失焦。先封住预览，保留途中题签。
	_departing = true
	_describe(target_id, state.currentSeason, "自%s出发" % _region(from_id), _description(target_id), Ink.GOLD)
	set_gamepad(host.using_gamepad())
	for b in _controls:
		b.disabled = true
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
		b.tooltip_text = ""
		b.modulate = Color.WHITE if _labels[b] == target_id else Color("a2abae")
	return true


func advance(delta: float) -> bool:
	var arrived := _road.advance(delta)
	_progress.value = _road.progress()
	return arrived
