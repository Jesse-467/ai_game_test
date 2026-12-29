extends Control
## 幕末先停留或启程，转场卷轴确认后才落地。终卷传承写入独立于普通存档。
const Ink = preload("res://ui/ink.gd")
const Seasons = preload("res://core/seasons.gd")
const Legacy = preload("res://core/legacy.gd")
const Text = preload("res://ui/chapter_text.gd")
const Reader = preload("res://ui/chapter_reader.gd")
const Question = preload("res://ui/book_question.gd")
const SCENE := preload("res://ui/scenes/ChapterScroll.tscn")
const ATMOSPHERE := {"guhong": "autumn", "qingnang": "winter", "qunxiong": "spring", "canyang": "fire"}

signal advance_season
signal stay
signal record
signal play(key: String)
signal close_book
signal repeat_legacy

enum Mode { NONE, DECIDE, RIDE, EPILOGUE }
enum Slot { BACK, MIDDLE, NEXT }
var _modal := Mode.NONE
var _art
var _view: Control
var _next: Callable
var _stamp: Label
var _reader: Reader
var _question: Question
var _buttons: Array[Button] = []
var _choice := -1
var _gamepad := false
var _unfinished := PackedStringArray()
var _save_failed := false
var _saved := false
var _preserved := false


func setup(art) -> void:
	_art = art
	mouse_filter = MOUSE_FILTER_STOP
	_view = SCENE.instantiate()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.get_node("%Heading").add_theme_font_override("font", Ink.heading())
	_stamp = _view.get_node("%Imprint")
	_reader = _view.get_node("%Stanzas")
	_reader.revealed.connect(_hint)
	_reader.overflow_changed.connect(_hint)
	_reader.gui_input.connect(_read_click)
	_view.gui_input.connect(_read_click)
	_question = _view.get_node("%Confirm")
	_question.approved.connect(_approved)
	_question.cancelled.connect(_cancelled)
	_question.visibility_changed.connect(_compose)
	for name_key in ["%Stay", "%Record", "%Advance"]:
		var button: Button = _view.get_node(name_key)
		button.pressed.connect(_choose.bind(_buttons.size()))
		_buttons.append(button)
	hide()


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if is_instance_valid(_question):
		_question.set_gamepad(enabled)
		_hint()


func _compose() -> void:
	_view.get_node("Margin").modulate.a = 0.0 if _question.visible else 1.0


func set_read_speed(cps: float) -> void:
	_reader.cps = cps
	if cps <= 0.0:
		_reader.show_full_text()


func prompt(state: Dictionary, remaining: PackedStringArray) -> void:
	var season: String = state.currentSeason
	var entry := Seasons.entry(season)
	var page: Array = Text.SCROLLS[season]
	_modal = Mode.DECIDE
	_save_failed = false
	_unfinished = remaining.duplicate()
	var note := "行装已备，仍可暂留。"
	if not remaining.is_empty():
		note = "尚未了结　" + "、".join(remaining) + "。"
		if season == "T0":
			# 机簧箱和道人入春还在。只有已经接下的寻马委托会在雪夜结束时错过。
			var horse_due: bool = state.worldFlags.get("FLAG_T0_HORSE_SEARCH", false) \
					and not state.worldFlags.get("FLAG_T0_HORSE_RETURNED", false)
			_unfinished.clear()
			if horse_due:
				_unfinished.append("老赵掌柜的寻马之托")
				note += "入春后，老赵掌柜的托付恐难再办。"
		else:
			note += "时节一过，旧事难追。"
	_set_page(entry.title + "　" + entry.era, page[0], page[1], note, page[3], page[4])
	_present(["暂留此地", "记下此行", page[2] if season != "T7" else ""], Slot.BACK)


func scroll(era: String, caption: String, body: String, done: Callable, season := "T1") -> void:
	_modal = Mode.RIDE
	_next = done
	var previous := Seasons.previous(season)
	var trip: Array = Text.SCROLLS[previous]
	var view: Array = Text.SCROLLS[season]
	_set_page(era, caption, body, "", "march" if season == "T1" else view[3], view[4])
	_present(["", "", "策马赴常山" if season == "T1" else trip[2]], Slot.NEXT)
	play.emit("BGM_WAR_SPRING")


func ending(state: Dictionary, preserved: bool, chronicle_saved: bool) -> void:
	if state.get("endingId", "") not in Text.ENDINGS:
		return
	_modal = Mode.EPILOGUE
	var id: String = state.endingId
	var page: Array = Text.ENDINGS[id]
	var changes := Legacy.fulfilled(state.worldFlags)
	var note := "九年行卷　" + ("、".join(changes) if not changes.is_empty() else "故人零落，道阻且长。")
	_set_page("初平三年　·　夏初　　汉末游侠传　终", page[0], Text.epilogue(state), note,
		_art.finale_key(id), ATMOSPHERE[id])
	_reader.set_company(state, _art)
	_present(["重读终卷", "同行留影", "合卷归去"], Slot.NEXT if preserved else Slot.MIDDLE)
	legacy_result(preserved, chronicle_saved)
	play.emit("levelUp")


func record_result(written: bool) -> void:
	if _modal != Mode.DECIDE:
		return
	_save_failed = not written
	_stamp.text = "已记下启程前的行程。" if written else "此行未能记下。可再试一次，或暂留此地。"
	_stamp.add_theme_color_override("font_color", Ink.JADE if written else Ink.RED)


func legacy_result(success: bool, chronicle_saved: bool) -> void:
	if _modal != Mode.EPILOGUE:
		return
	_saved = chronicle_saved
	_preserved = success
	_stamp.visible = true
	_stamp.add_theme_color_override("font_color", Ink.JADE if success else Ink.RED)
	if success:
		_stamp.text = "终卷与传承已记下。旧日情义，留待他年。"
		_buttons[Slot.MIDDLE].text = "同行留影"
	elif chronicle_saved:
		_stamp.text = "终卷已记下，传承尚未记全。可在此重记。"
		_buttons[Slot.MIDDLE].text = "重记传承"
	else:
		_stamp.text = "终卷未能写入，离开前请再试一次。"
		_buttons[Slot.MIDDLE].text = "补记终卷"
	if not success:
		_focus(Slot.MIDDLE)


func _set_page(era: String, caption: String, body: String, note: String, painting: String, weather: String) -> void:
	_question.hide()
	_view.get_node("%Painting").texture = _art.backdrop(painting)
	_view.get_node("%Flurry").climate = weather
	_view.get_node("%Era").text = era
	_view.get_node("%Heading").text = caption
	_view.get_node("%Heading").add_theme_font_size_override("font_size", 41 if caption.length() >= 13 else 49)
	_stamp.visible = _modal == Mode.DECIDE
	_stamp.text = ""
	_reader.bind(body, note, _modal in [Mode.RIDE, Mode.EPILOGUE])


func _present(actions: Array, default_index: int) -> void:
	for i in _buttons.size():
		_buttons[i].text = actions[i]
		_buttons[i].visible = not actions[i].is_empty()
	_focus(default_index)
	_hint()
	show()


func _focus(index: int) -> void:
	if index == _choice or not _buttons[index].visible:
		return
	_choice = index
	for i in _buttons.size():
		Ink.style_button(_buttons[i], i == index)


func _choose(index: int) -> void:
	if not is_visible_in_tree() or _question.visible or not _buttons[index].visible:
		return
	# 正文未展完时，鼠标点行动键也只展开，不把这次点击带到下一幕。
	_focus(index)
	if _reader.show_full_text():
		return
	match _modal:
		Mode.DECIDE: _departure(index)
		Mode.EPILOGUE: _end_choice(index)
		Mode.RIDE: _finish(_next)


func _departure(index: int) -> void:
	match index:
		Slot.BACK: _finish(stay.emit)
		Slot.MIDDLE: record.emit()
		Slot.NEXT:
			if _save_failed:
				var warning := "启程后，时节将更替。"
				if not _unfinished.is_empty():
					warning = "还有未尽之事，时节更替后可能错过。\n" + "、".join(_unfinished)
				_question.ask("仍要启程？", "刚才的行程未能记下", warning, "稍后再试", "仍要启程")
			elif not _unfinished.is_empty():
				_question.ask("就此启程？", "尚有 %d 件未了之事\n%s" % [_unfinished.size(), "、".join(_unfinished)],
					"启程后时节更替，部分旧事将无法再办。", "再想想", "仍要启程")
			else:
				_finish(advance_season.emit)


func _end_choice(index: int) -> void:
	match index:
		Slot.BACK:
			_reader.read(true)
			if _preserved:
				_buttons[Slot.MIDDLE].text = "同行留影"
			_hint()
		Slot.MIDDLE:
			if not _preserved:
				repeat_legacy.emit()
			elif _reader.company_open():
				_reader.read(false)
				_buttons[Slot.MIDDLE].text = "同行留影"
			else:
				_reader.show_company()
				_buttons[Slot.MIDDLE].text = "返回终卷"
			_hint()
		Slot.NEXT:
			if _preserved:
				_finish(close_book.emit)
			elif _saved:
				_question.ask("传承尚未记全", "终卷已经记下",
					"现在合卷，日后还可从卷首重读本卷，再补记传承。", "返回补记", "仍要合卷")
			else:
				_question.ask("终卷尚未记下", "此刻离去，或将失去本次结局",
					"下次可能只能从此前的行程继续。可先返回重试。", "返回补记", "仍要合卷")


func _approved() -> void:
	if _modal == Mode.DECIDE:
		_finish(advance_season.emit)
	elif _modal == Mode.EPILOGUE:
		_finish(close_book.emit)


func _cancelled() -> void:
	_focus(Slot.BACK if _modal == Mode.DECIDE else Slot.MIDDLE)


func _finish(action: Callable) -> void:
	_reader.stop()
	_next = Callable()
	_modal = Mode.NONE
	hide()
	if action.is_valid():
		action.call()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			get_viewport().set_input_as_handled()


func _read_click(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or _question.visible:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_reader.show_full_text()
	elif event.button_index == MOUSE_BUTTON_LEFT and _reader.show_full_text():
		accept_event()


func _hint() -> void:
	if _modal == Mode.NONE:
		return
	var hint: Label = _view.get_node("%Instructions")
	var line: String
	if _reader.revealing():
		line = "A 展开全文" if _gamepad else "点击画卷或按回车，展开全文"
	elif _modal == Mode.RIDE:
		line = "A 继续" if _gamepad else "按回车继续"
	elif _modal == Mode.DECIDE:
		line = "左右选择　A 确认　B 暂留　Menu 存档" if _gamepad else "左右选择　回车确认　Esc 暂留　F5 存档"
	elif _reader.company_open():
		line = "B 返回终卷　　上下翻阅" if _gamepad else "Esc 返回终卷　　上下翻阅"
	else:
		line = "左右选择　A 确认　上下翻阅" if _gamepad else "左右选择　回车确认　上下或滚轮翻阅"
	if _reader.more_below and not _reader.revealing():
		line += "　·　下方还有内容"
	hint.text = line


func control_context() -> String:
	if _question.visible:
		return "chapter_confirm"
	if _modal == Mode.EPILOGUE:
		return "company" if _reader.company_open() else "ending"
	return "ride_scroll" if _modal == Mode.RIDE else "chapter"


func on_key(event: InputEventKey) -> void:
	if not is_visible_in_tree() or not event.pressed or event.echo:
		return
	if _question.visible:
		_question.on_key(event)
		return
	match event.keycode:
		KEY_LEFT, KEY_RIGHT, KEY_TAB:
			var step := -1 if event.keycode == KEY_LEFT or (event.keycode == KEY_TAB and event.shift_pressed) else 1
			for i in range(1, _buttons.size() + 1):
				var candidate := posmod(_choice + i * step, _buttons.size())
				if _buttons[candidate].visible:
					_focus(candidate)
					break
		KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END:
			_reader.turn(event.keycode)
		KEY_ENTER, KEY_SPACE, KEY_E, KEY_KP_ENTER:
			_choose(_choice)
		KEY_ESCAPE:
			if _modal == Mode.DECIDE:
				_finish(stay.emit)
			elif _modal == Mode.EPILOGUE and _reader.company_open():
				_end_choice(Slot.MIDDLE)
		KEY_F5:
			if _modal == Mode.DECIDE:
				record.emit()
