extends "res://menus/views/folio.gd"
## 地名牌和左册共用同一条出行命令。画卷展示时节内已经得知的去处，旧地仅记足迹。

const Road = preload("res://menus/views/road.gd")
const Lineup = preload("res://menus/domain/lineup.gd")
const LEAF = preload("res://menus/scenes/TravelScroll.tscn")
const SEAL_SCENE = preload("res://menus/scenes/MapSeal.tscn")
const STOPS := {"map": "当季驿路", "cultivation": "武学行囊", "chronicle": "山河志"}

var _road: Road
var _caption: Label
var _progress: ProgressBar
var _controls: Array[Button] = []
var _labels: Dictionary = {}
var _home: String
var _hovered: Button
var _focused: Button
var _history: Array[Button] = []
var _departing := false


func build() -> void:
	_home = state.currentMapId
	frame("九州行脚图", "行", "只在州郡间赶路，途中不改时节。")
	tabs(STOPS, "map")
	var view: VBoxContainer = LEAF.instantiate()
	sheet.get_node("%Content").add_child(view)
	_road = view.get_node("%Road")
	_caption = view.get_node("%Caption")
	_progress = view.get_node("%Travel")
	_progress.add_theme_stylebox_override("background", Ink.box(Color("0f2329a3"), Color.TRANSPARENT, 0, 3))
	_progress.add_theme_stylebox_override("fill", Ink.box(Ink.JADE, Color.TRANSPARENT, 0, 3))
	var places: Array[String] = ui.atlas.stops(state)
	_road.configure(host, _home, places)
	_caption.text = _description(_home)
	_ledger(places)
	for id in places:
		_pin(id)
	_party()
	seal_page()


func _region(id: String) -> String:
	return Regions.display_region(db.MAPS[id], state)


func _description(id: String) -> String:
	return Regions.display_description(db.MAPS[id], state)


func _ledger(places: Array[String]) -> void:
	text_line(side, "驿路簿", 24, Ink.GOLD)
	var routes := index_roll()
	var reachable := 0
	var restriction := ""
	for id in places:
		var allowed: bool = ui.atlas.can_travel(state, id)
		var status := "此地" if id == _home else ("可往" if allowed else "暂闭")
		var note: String = _description(id) if id == _home else "策马前往"
		if id != _home and not allowed:
			note = ui.atlas.restricted_reason(state, id)
			if restriction.is_empty():
				restriction = note
		if allowed:
			reachable += 1
		var b := tile(routes, "travel_" + id, _region(id), note, status, null,
				ui.ride_action(id), id == _home)
		_wire(b, id, allowed)
	_past(routes)
	if reachable > 0:
		foot("点选卷上地名或驿路簿启程。途中按 Esc 或 M 取消。")
	elif not restriction.is_empty():
		# 暂闭的条目不接收键盘焦点。卷底另显已知驿站的完整事由，不询问未知地区。
		foot(restriction, Ink.GOLD)
	else:
		foot("眼下尚无可往的驿站，留在此处看看吧。")


func _past(parent: VBoxContainer) -> void:
	var history: Array[String] = ui.atlas.past(state)
	if history.is_empty():
		return
	text_line(parent, "往日足迹", 19, Ink.GOLD)
	for id in history:
		var entry := button(parent, "remember_" + id, _region(id), _review.bind(id))
		entry.tooltip_text = "翻阅旧地见闻"
		_history.append(entry)


func _review(id: String) -> void:
	if _departing or ui.riding or id not in ui.atlas.past(state):
		return
	_hovered = null
	_focused = null
	for b in _controls:
		b.modulate = Color.WHITE
	_road.preview("")
	var season: String = ui.atlas.last_visit(state, id)
	var recalled := {"currentSeason": season, "worldFlags": state.worldFlags}
	var memory := Regions.display_description(db.MAPS[id], recalled)
	_caption.text = "%s　·　%s　·　%s" % [ui.atlas.era(season), _region(id), memory]
	_caption.add_theme_color_override("font_color", Ink.MUTED)


## 控件的定位点取自画卷内的归一化坐标。实际热区、字体与伸缩由 MapSeal.tscn 负责。
func _pin(id: String) -> void:
	var mark := _road.marker(id)
	if mark.is_empty():
		return
	var b: Button = SEAL_SCENE.instantiate()
	_road.add_child(b)
	action_button(b, ui.ride_action(id), id == _home, 19)
	b.name = "pin_" + id
	# 键盘在驿路簿只列一次同一地点。画卷仍可用鼠标点选地名。
	b.set_meta("skip_keys", true)
	b.text = _region(id).get_slice("·", 1)
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	b.set_anchor(SIDE_LEFT, mark.sign[0], true)
	b.set_anchor(SIDE_RIGHT, mark.sign[0], true)
	b.set_anchor(SIDE_TOP, mark.sign[1], true)
	b.set_anchor(SIDE_BOTTOM, mark.sign[1], true)
	b.add_theme_stylebox_override("normal", Ink.box(Color("153939ee"), Ink.GOLD, 1, 12, 5))
	if not ui.atlas.can_travel(state, id):
		var color := Color("225447e6") if id == _home else Color("10212ad1")
		b.add_theme_stylebox_override("disabled", Ink.box(color, Ink.GOLD, 1, 12, 5))
		b.add_theme_color_override("font_disabled_color", Ink.JADE if id == _home else Ink.MUTED)
	_wire(b, id, ui.atlas.can_travel(state, id))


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
	_preview(_labels[target] if target else "")


func _preview(id: String) -> void:
	if ui.riding:
		return
	var key := _home if id.is_empty() else id
	var allowed: bool = ui.atlas.can_travel(state, key)
	_road.preview(key if allowed else "")
	_caption.text = _description(key)
	if key != _home and not allowed:
		_caption.text = ui.atlas.restricted_reason(state, key)
	_caption.add_theme_color_override("font_color", Ink.GOLD if allowed else Ink.TEXT)
	for b in _controls:
		b.modulate = Color.WHITE if id.is_empty() or _labels[b] == id else Color("bdccc8")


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
	_caption.text = "%s　赴　%s" % [_region(from_id), _region(target_id)]
	_caption.add_theme_color_override("font_color", Ink.GOLD)
	foot("驿马在途，按 Esc 或 M 取消行程。")
	for b in _controls:
		b.disabled = true
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
		b.tooltip_text = ""
		b.modulate = Color.WHITE if _labels[b] == target_id else Color("a2abae")
	for entry in _history:
		entry.disabled = true
		entry.mouse_default_cursor_shape = Control.CURSOR_ARROW
		entry.tooltip_text = ""
	return true


func advance(delta: float) -> bool:
	var arrived := _road.advance(delta)
	_progress.value = _road.progress()
	return arrived
