extends Control
## 演出、正文与选择分段接管输入。使用静态 DialogueBox.tscn 容器树，杜绝文字与选项重叠。
const Ink = preload("res://ui/ink.gd")
const EvidencePicker = preload("res://ui/evidence_picker.gd")
const Detail = preload("res://ui/clue_detail.gd")
const Keepsake = preload("res://ui/keepsake.gd")
const Line = preload("res://ui/dialogue_line.gd")
const DIALOGUE_SCENE := preload("res://ui/scenes/DialogueBox.tscn")
const CHOICE_SCENE := preload("res://ui/scenes/DialogueChoice.tscn")
const SCENES := {"T1_S03": "oil_lamp", "T1_S17": "firelight"}
const ACCEPT := [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]
const BACK := [KEY_LEFT, KEY_UP, KEY_A, KEY_W]
const FORWARD := [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S]
const SKIP_HINT := "点击或按 E、空格、回车显示全文"
const CONTINUE_HINT := "点击继续    ·    E  /  空格  /  回车"
const CHOOSE_HINT := "方向键或 Tab 选择    ·    E / 空格 / 回车确认    ·    数字键或点击直选"
const SINGLE_HINT := "点击选项，或按 E、空格、回车确认"
const FOCUS_HINT := "E / 空格 / 回车确认    ·    数字键直选    ·    Esc 取消选中"
const PAD_HINT := "方向键或 LB / RB 选择    ·    A 确认    ·    B 取消选中"

signal sound(key: String)
signal staging(step: Dictionary)
signal recalled(speaker: String, message: String, reply: bool)
signal history_requested

var _art
var _steps: Array
var _done: Callable
var _at := 0
var _line := Line.new()
var _complete := false
var _view: Control
var _proof: CenterContainer
var _options: HBoxContainer
var _hint: Label
var _recall: Button
var _choices: VBoxContainer
var _buttons: Array[Button] = []
var _focus := -1
var _panel: PanelContainer
var _keepsake := Keepsake.new()
var _detail := Detail.new()
var _prelude := 0.0
var _director
var _picker := EvidencePicker.new()
var _serial := 0
var _scene: TextureRect
var _showing_clues := false
var _gamepad := false


func setup(art, director = null) -> void:
	_director = director
	_art = art
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	_view = DIALOGUE_SCENE.instantiate()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_scene = _view.get_node("%SceneBackdrop")
	_panel = _view.get_node("%DialoguePanel")
	var backing := Ink.box(Color("0c1b23eb"), Color("d9b574ab"), 1, 16)
	backing.anti_aliasing = true
	_panel.add_theme_stylebox_override("panel", backing)

	_line.bind(_view)

	_hint = _view.get_node("%HintLabel")
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Ink.GOLD)

	_recall = _view.get_node("%Recall")
	_recall.icon = _art.icon_for("records")
	_recall.pressed.connect(_request_history)

	_choices = _view.get_node("%ChoicesBox")
	_options = _view.get_node("%ChoicesAlign")
	_proof = _view.get_node("%EvidenceMount")
	_proof.add_child(_picker)
	_picker.submitted.connect(_choose)
	_picker.clicked.connect(sound.emit.bind("click"))
	_picker.history_requested.connect(_request_history)
	_picker.hide()

	var keepsake_mount: Control = _view.get_node("%KeepsakeMount")
	_detail.mount(keepsake_mount, _art)
	keepsake_mount.add_child(_keepsake)
	_keepsake.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_keepsake.setup(sound.emit)

	hide()
	set_process(false)


## 即时显字也要等分镜、纸面显字及合符动作完成。换档只影响尚未读到的字。
func set_read_speed(cps: float) -> void:
	_line.cps = maxf(0.0, cps)


func set_gamepad(enabled: bool) -> void:
	if _gamepad == enabled:
		return
	_gamepad = enabled
	_picker.set_gamepad(enabled)
	if visible and _hint != null and not _busy():
		_update_hint()


func can_recall() -> bool:
	return _ready_for_input() and _complete


func control_context() -> String:
	if not _complete:
		return "revealing"
	if _showing_clues:
		return "proof"
	return "dialogue" if _buttons.is_empty() else "reply"


func _ready_for_input() -> bool:
	return is_visible_in_tree() and can_process() and not _busy()


func _request_history() -> void:
	if can_recall():
		history_requested.emit()


## 仅记录屏幕上已经揭示的称呼与正文。保留 [C] 等操作提示，不保留指令、答案或回调。
func _remember(speaker: String, message: String, reply: bool) -> void:
	if not message.strip_edges().is_empty():
		recalled.emit(speaker, message, reply)


func open(steps: Array, done: Callable = Callable()) -> void:
	if steps.is_empty():
		if done.is_valid():
			done.call()
		return
	_steps = steps
	_at = 0
	_done = done
	show()
	_render()


func _render() -> void:
	_serial += 1
	var step: Dictionary = _steps[_at]
	var scene_id: String = step.get("scene_id", "")
	_scene.texture = _art.backdrop(SCENES[scene_id]) if SCENES.has(scene_id) else null
	_clear_choices()
	_line.present(step, _art)
	_complete = false
	_recall.disabled = true
	_recall.mouse_default_cursor_shape = CURSOR_ARROW
	_hint.text = ""
	var cue: String = step.get("cue", "")
	if not cue.is_empty() and cue != "SFX_TOKEN_CLICK":
		sound.emit(cue)
	_keepsake.stage(step)
	_prelude = maxf(float(step.get("prelude_ms", 0)) / 1000.0, _keepsake.silent_intro())
	_panel.visible = _prelude <= 0.0
	if _panel.visible:
		_detail.stage(step)
	else:
		_detail.close()
	staging.emit(step)
	set_process(true)
	if _line.cps == 0.0 and not _busy():
		_reveal()


func _busy() -> bool:
	return _prelude > 0.0 or _keepsake.busy() or (_director != null and _director.busy)


func _process(delta: float) -> void:
	if _prelude > 0.0:
		if delta < _prelude:
			_prelude -= delta
			return
		delta -= _prelude
		_prelude = 0.0
		_panel.show()
		_detail.stage(_steps[_at])
	var finished := _line.tick(delta, _keepsake.readable(_line.length))
	if _busy():
		return
	if finished:
		_reveal()
	elif _hint.text.is_empty():
		_update_hint()


func _update_hint() -> void:
	if not _complete:
		_hint.text = "A  显示全文" if _gamepad else SKIP_HINT
	elif _buttons.is_empty():
		_hint.text = "A  继续" if _gamepad else CONTINUE_HINT
	elif _buttons.size() == 1:
		_hint.text = "A  确认" if _gamepad else SINGLE_HINT
	elif _gamepad:
		_hint.text = PAD_HINT
	else:
		_hint.text = FOCUS_HINT if _focus >= 0 else CHOOSE_HINT


func _reveal() -> void:
	if _complete or not visible:
		return
	set_process(false)
	_line.reveal()
	_complete = true
	_recall.disabled = false
	_recall.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_remember(_line.speaker, _line.message, false)
	var choices: Array = _steps[_at].get("choices", [])
	if choices.is_empty():
		_update_hint()
		return
	if choices[0].has("icon_id"):
		_showing_clues = true
		_panel.hide()
		_proof.show()
		var claim: Dictionary = _steps[_at]
		_picker.present(_art, choices, _serial, claim.get("scene_part", ""), claim)
		return
	_draw_choices(choices)
	_update_hint()


func _draw_choices(choices: Array) -> void:
	var font := _hint.get_theme_font("font")
	var captions: Array[String] = []
	var longest := 0.0
	for i in choices.size():
		var caption := "%d　%s" % [i + 1, Line.visible_words(choices[i].label)]
		captions.append(caption)
		longest = maxf(longest, font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x)
	_options.show()
	# 选项宽度随安全区和最长一项调整。宽度不足时由按钮容器自然折行。
	var available := _options.size.x if _options.size.x > 0.0 else _panel.size.x
	var width := minf(ceilf(longest) + 64.0, available)
	for i in captions.size():
		var btn: Button = CHOICE_SCENE.instantiate()
		btn.name = "Choice_%d" % i
		btn.text = captions[i]
		btn.pressed.connect(_choose.bind(i, _serial))
		btn.gui_input.connect(_choice_pointer.bind(i, _serial))
		btn.custom_minimum_size.x = maxf(btn.custom_minimum_size.x, width)
		btn.add_theme_font_override("font", font)
		_choices.add_child(btn)
		_style_choice(btn, false)
		_buttons.append(btn)


func _style_choice(button: Button, selected: bool) -> void:
	Ink.style_button(button, selected)
	for state in ["normal", "hover", "pressed"]:
		var fill := button.get_theme_stylebox(state) as StyleBoxFlat
		fill.set_corner_radius_all(14)
		fill.border_width_left = 5 if selected else 1
		fill.content_margin_left = 20
		fill.content_margin_right = 20
		fill.anti_aliasing = true
		fill.bg_color = Color(fill.bg_color, 0.79)
		if selected and state == "normal":
			fill.bg_color = Color("225248db")
			fill.border_color = Ink.GOLD


## 真实移动到另一项时解除旧键盘高亮。新按钮在指针下出现不会替玩家选中。
func _choice_pointer(event: InputEvent, index: int, revision: int) -> void:
	if not event is InputEventMouseMotion or event.relative.is_zero_approx():
		return
	if revision != _serial or _focus < 0 or index == _focus or not _ready_for_input():
		return
	_highlight(-1, false)
	_update_hint()


func _highlight(index: int, audible := true) -> void:
	if index == _focus:
		return
	if _focus >= 0:
		_style_choice(_buttons[_focus], false)
	_focus = index
	if index >= 0:
		_style_choice(_buttons[index], true)
	if audible:
		sound.emit("click")


func _clear_choices() -> void:
	_showing_clues = false
	_focus = -1
	_buttons.clear()
	_picker.close()
	_proof.hide()
	_options.hide()
	Ink.clear(_choices)


func _choose(index: int, revision: int) -> void:
	if revision != _serial or not _complete or not _ready_for_input():
		return
	var choices: Array = _steps[_at].get("choices", [])
	if index < 0 or index >= choices.size():
		return
	var action: Callable = choices[index].get("action", Callable())
	var title := _picker.submission_title() if _showing_clues else "选择"
	_remember(title, Line.visible_words(choices[index].label), true)
	_close(action)


func advance() -> void:
	if not _ready_for_input():
		return
	if not _complete:
		_reveal()
		return
	if not _steps[_at].get("choices", []).is_empty():
		return
	_at += 1
	if _at >= _steps.size():
		_close(_done)
	else:
		sound.emit("click")
		_render()


func _close(next: Callable) -> void:
	# 先让全部旧按钮失效，再调用可能同步打开下一场的剧情逻辑。
	_serial += 1
	set_process(false)
	_complete = false
	_steps = []
	_done = Callable()
	_clear_choices()
	_scene.texture = null
	_keepsake.close()
	_detail.close()
	hide()
	sound.emit("click")
	if next.is_valid():
		next.call()


func on_key(event: InputEventKey) -> void:
	if not event.pressed or event.echo or not _ready_for_input():
		return
	var key := event.keycode
	if not _complete or _steps[_at].get("choices", []).is_empty():
		if key in ACCEPT:
			advance()
		return
	var number := _number_index(key)
	if number >= 0:
		if _showing_clues:
			_picker.select(number, _serial)
		else:
			_choose(number, _serial)
	elif key == KEY_F and _showing_clues:
		_picker.toggle_compare()
	elif key in [KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN]:
		var last := key in [KEY_END, KEY_PAGEDOWN]
		if _showing_clues:
			_picker.edge(last)
		else:
			_highlight(_buttons.size() - 1 if last else 0)
			_update_hint()
	elif key in BACK or key in FORWARD or key == KEY_TAB:
		var reverse := key in BACK or (key == KEY_TAB and event.shift_pressed)
		_move_focus(-1 if reverse else 1)
	elif key == KEY_ESCAPE:
		_cancel_focus()
	elif key in ACCEPT:
		if _showing_clues:
			_picker.confirm(_serial)
		elif _buttons.size() == 1:
			_choose(0, _serial)
		elif _focus >= 0:
			_choose(_focus, _serial)
		else:
			_hint.text = "请先用方向键或 LB / RB 选定一项" if _gamepad else "请先按方向键选定一项，或按数字键直选"


func _cancel_focus() -> void:
	if _showing_clues:
		_picker.unselect()
	else:
		_highlight(-1)
		_update_hint()


func _number_index(key: Key) -> int:
	if key >= KEY_1 and key <= KEY_9:
		return key - KEY_1
	if key >= KEY_KP_1 and key <= KEY_KP_9:
		return key - KEY_KP_1
	return -1


func _move_focus(change: int) -> void:
	if _showing_clues:
		_picker.move_focus(change)
	elif not _buttons.is_empty():
		var start := 0 if change > 0 else _buttons.size() - 1
		_highlight(start if _focus < 0 else posmod(_focus + change, _buttons.size()))
		_update_hint()


func _input(event: InputEvent) -> void:
	# 双击的第一下可揭示全文。不能让第二下按到刚在光标下出现的选项。
	if not event is InputEventMouseButton or not event.pressed or not _ready_for_input():
		return
	if not _complete or (_buttons.is_empty() and not _showing_clues):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		if not event.double_click:
			_cancel_focus()
	elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
	elif event.button_index == MOUSE_BUTTON_WHEEL_UP and not _showing_clues:
		accept_event()
		_request_history()
