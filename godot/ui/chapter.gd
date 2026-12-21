extends Control
## 幕末先停留或启程，转场卷轴确认后才落地。终卷传承写入独立于普通存档。
const Ink = preload("res://ui/ink.gd")
const Seasons = preload("res://core/seasons.gd")
const Legacy = preload("res://core/legacy.gd")
const Text = preload("res://ui/chapter_text.gd")
const SCENE := preload("res://ui/scenes/ChapterScroll.tscn")

signal advance_season
signal stay
signal record
signal play(key: String)
signal close_book
signal repeat_legacy

enum Mode { NONE, DECIDE, RIDE, EPILOGUE }
var _modal := Mode.NONE
var _art
var _view: Control
var _next: Callable
var _reveal: Tween
var _paragraph: Label
var _footnote: Label
var _stamp: Label
var _reading: ScrollContainer
var _buttons: Array[Button] = []
var _choice := 0


func setup(art) -> void:
	_art = art
	mouse_filter = MOUSE_FILTER_STOP
	_view = SCENE.instantiate()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.get_node("%Heading").add_theme_font_override("font", Ink.heading())
	_paragraph = _view.get_node("%Prose")
	_footnote = _view.get_node("%Remains")
	_stamp = _view.get_node("%Imprint")
	_reading = _view.get_node("%Stanzas")
	for name_key in ["%Stay", "%Record", "%Advance"]:
		var button: Button = _view.get_node(name_key)
		var index := _buttons.size()
		button.pressed.connect(_choose.bind(index))
		button.mouse_entered.connect(_focus.bind(index))
		_buttons.append(button)
	hide()


func prompt(state: Dictionary, remaining: PackedStringArray) -> void:
	var season: String = state.currentSeason
	var entry := Seasons.entry(season)
	var page: Array = Text.SCROLLS[season]
	_modal = Mode.DECIDE
	var note := "行装已备，仍可暂留。"
	if not remaining.is_empty():
		note = "尚未了结　" + "、".join(remaining) + "。"
		if season == "T0" and state.worldFlags.get("FLAG_T0_HORSE_SEARCH", false) \
				and not state.worldFlags.get("FLAG_T0_HORSE_RETURNED", false):
			note += "入春后，老赵掌柜的托付恐难再办。"
		elif season != "T0":
			note += "时节一过，旧事难追。"
	_set_page(entry.title + "　" + entry.era, page[0], page[1], note, page[3], page[4])
	_present(["暂留此地", "记下此行", page[2] if season != "T7" else ""], 0)


func scroll(era: String, caption: String, body: String, done: Callable, season := "T1") -> void:
	_modal = Mode.RIDE
	_next = done
	var previous := Seasons.previous(season)
	var trip: Array = Text.SCROLLS[previous]
	var view: Array = Text.SCROLLS[season]
	_set_page(era, caption, body, "", "march" if season == "T1" else view[3], view[4])
	_present(["", "", "策马赴常山" if season == "T1" else trip[2]], 2)
	play.emit("BGM_WAR_SPRING")


func ending(state: Dictionary, preserved: bool, chronicle_saved: bool) -> void:
	if state.get("endingId", "") not in Text.ENDINGS:
		return
	_modal = Mode.EPILOGUE
	var id: String = state.endingId
	var page: Array = Text.ENDINGS[id]
	var changes := Legacy.fulfilled(state.worldFlags)
	var note := "九年行卷　" + ("、".join(changes) if not changes.is_empty() else "故人零落，道阻且长。")
	var background: String = _art.finale_key(id)
	var atmosphere := {"guhong": "autumn", "qingnang": "winter", "qunxiong": "spring", "canyang": "fire"}
	_set_page("初平三年　·　夏初　　汉末游侠传　终", page[0], Text.epilogue(state), note,
		background, atmosphere[id])
	_present(["重读终卷", "重记传承", "合卷归去"], 2)
	legacy_result(preserved, chronicle_saved)
	play.emit("levelUp")


func legacy_result(success: bool, chronicle_saved: bool) -> void:
	_stamp.visible = true
	_stamp.text = "行卷已藏，旧日情义，留待他年。" if success else "传承尚未记全，请再试一次。"
	_buttons[1].text = "重记传承" if chronicle_saved else "补记终卷"
	if not chronicle_saved:
		_stamp.text = "终卷未能写入，离开前请再试一次。"
	_stamp.add_theme_color_override("font_color", Ink.JADE if success else Ink.RED)
	_buttons[1].visible = not success
	if _choice == 1 and success:
		_focus(2)


func _set_page(era: String, caption: String, body: String, note: String, painting: String, weather: String) -> void:
	_view.get_node("%Painting").texture = _art.backdrop(painting)
	_view.get_node("%Flurry").climate = weather
	_view.get_node("%Era").text = era
	_view.get_node("%Heading").text = caption
	_view.get_node("%Heading").add_theme_font_size_override("font_size", 41 if caption.length() >= 13 else 49)
	_paragraph.text = body
	_footnote.visible = not note.is_empty()
	_footnote.text = note
	_stamp.hide()
	_reading.scroll_vertical = 0
	_read()


func _read() -> void:
	if is_instance_valid(_reveal):
		_reveal.kill()
	_paragraph.visible_ratio = 1.0
	if _modal in [Mode.RIDE, Mode.EPILOGUE]:
		_paragraph.visible_ratio = 0.0
		_reveal = create_tween()
		_reveal.tween_property(_paragraph, "visible_ratio", 1.0, clampf(_paragraph.text.length() * 0.038, 1.0, 5.5))


func _present(actions: Array, default_index: int) -> void:
	for i in _buttons.size():
		_buttons[i].text = actions[i]
		_buttons[i].visible = not actions[i].is_empty()
	_focus(default_index)
	show()


func _focus(index: int) -> void:
	if not _buttons[index].visible:
		return
	_choice = index
	for i in _buttons.size():
		Ink.style_button(_buttons[i], i == index)


func _choose(index: int) -> void:
	if not visible or not _buttons[index].visible:
		return
	if _modal == Mode.DECIDE:
		match index:
			0: _finish(stay.emit)
			1: record.emit()
			2: _finish(advance_season.emit)
		return
	if _modal == Mode.EPILOGUE:
		match index:
			0:
				_reading.scroll_vertical = 0
				_read()
			1: repeat_legacy.emit()
			2: _finish(close_book.emit)
	elif _modal == Mode.RIDE:
		_finish(_next)


func _finish(action: Callable) -> void:
	if is_instance_valid(_reveal):
		_reveal.kill()
	_next = Callable()
	_modal = Mode.NONE
	hide()
	if action.is_valid():
		action.call()


func on_key(event: InputEventKey) -> void:
	match event.keycode:
		KEY_LEFT, KEY_RIGHT, KEY_TAB:
			var step := -1 if event.keycode == KEY_LEFT or event.shift_pressed else 1
			for i in range(1, _buttons.size() + 1):
				var candidate := posmod(_choice + i * step, _buttons.size())
				if _buttons[candidate].visible:
					_focus(candidate)
					break
		KEY_UP, KEY_DOWN:
			_reading.scroll_vertical += -52 if event.keycode == KEY_UP else 52
		KEY_ENTER, KEY_SPACE, KEY_E, KEY_KP_ENTER:
			if _paragraph.visible_ratio < 1.0 and is_instance_valid(_reveal):
				_reveal.kill()
				_paragraph.visible_ratio = 1.0
			else:
				_choose(_choice)
		KEY_ESCAPE:
			if _modal == Mode.DECIDE:
				_finish(stay.emit)
		KEY_F5:
			if _modal == Mode.DECIDE:
				record.emit()
