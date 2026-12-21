extends Control
## 演出、正文与选择分段接管输入。使用静态 DialogueBox.tscn 容器树，杜绝文字与选项重叠。
const Ink = preload("res://ui/ink.gd")
const EvidencePicker = preload("res://ui/evidence_picker.gd")
const Detail = preload("res://ui/clue_detail.gd")
const Keepsake = preload("res://ui/keepsake.gd")
const DIALOGUE_SCENE := preload("res://ui/scenes/DialogueBox.tscn")
const CHOICE_SCENE := preload("res://ui/scenes/DialogueChoice.tscn")
const SCENES := {"T1_S03": "oil_lamp", "T1_S17": "firelight"}
const CPS := 90.9
const ACCEPT := [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]
const BACK := [KEY_LEFT, KEY_UP, KEY_A, KEY_W]
const FORWARD := [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S]
const SKIP_HINT := "点击或按 E、空格、回车显示全文"
const CONTINUE_HINT := "点击继续    ·    E  /  空格  /  回车"
const CHOOSE_HINT := "方向键或 Tab 选择    ·    E / 空格 / 回车确认    ·    数字键或点击直选"
const SINGLE_HINT := "点击选项，或按 E、空格、回车确认"

signal sound(key: String)
signal staging(step: Dictionary)

var _art
var _steps: Array
var _done: Callable
var _at := 0
var _clock := 0.0
var _complete := false
var _view: Control
var _speaker: Label
var _title: Label
var _mood: Label
var _words: RichTextLabel
var _proof: CenterContainer
var _options: HBoxContainer
var _hint: Label
var _portrait: TextureRect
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


func setup(art, director = null) -> void:
	_director = director
	_art = art
	mouse_filter = MOUSE_FILTER_STOP
	_view = DIALOGUE_SCENE.instantiate()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_scene = _view.get_node("%SceneBackdrop")
	_panel = _view.get_node("%DialoguePanel")
	var backing := Ink.box(Color("0c1b23eb"), Color("d9b574ab"), 1, 16)
	backing.anti_aliasing = true
	_panel.add_theme_stylebox_override("panel", backing)

	_portrait = _view.get_node("%Portrait")
	_speaker = _view.get_node("%SpeakerLabel")
	_speaker.add_theme_font_override("font", Ink.heading())
	_speaker.add_theme_font_size_override("font_size", 35)
	_speaker.add_theme_color_override("font_color", Ink.GOLD)

	_title = _view.get_node("%TitleLabel")
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", Ink.MUTED)

	_mood = _view.get_node("%MoodLabel")
	_mood.add_theme_font_size_override("font_size", 17)
	_mood.add_theme_color_override("font_color", Ink.JADE)

	_words = _view.get_node("%BodyLabel")
	_words.add_theme_color_override("default_color", Ink.TEXT)
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING

	_hint = _view.get_node("%HintLabel")
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Ink.GOLD)

	_choices = _view.get_node("%ChoicesBox")
	_options = _view.get_node("%ChoicesAlign")
	_proof = _view.get_node("%EvidenceMount")
	_proof.add_child(_picker)
	_picker.submitted.connect(_choose)
	_picker.clicked.connect(sound.emit.bind("click"))
	_picker.hide()

	var keepsake_mount: Control = _view.get_node("%KeepsakeMount")
	_detail.mount(keepsake_mount, _art)
	keepsake_mount.add_child(_keepsake)
	_keepsake.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_keepsake.setup(sound.emit)

	hide()
	set_process(false)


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
	_identity(step)
	_words.text = step.text
	_words.visible_characters = 0
	_clock = 0.0
	_complete = false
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


func _busy() -> bool:
	return _prelude > 0.0 or _keepsake.busy() or (_director != null and _director.busy)


func _identity(step: Dictionary) -> void:
	var narrative: bool = step.get("id") == "narrator"
	_portrait.texture = _art.icon_for("records") if narrative else _art.portrait(step)
	var psize := 122.0 if narrative else 196.0
	_portrait.custom_minimum_size = Vector2(psize, psize)
	var speaker_name: String = "江湖记事" if narrative else step.name
	_fit_font(_speaker, speaker_name, 294.0, 35)
	var title: String = "" if narrative else step.get("title", "")
	if not title.is_empty() and title != speaker_name:
		_title.visible = true
		_fit_font(_title, title, 240.0, 18)
	else:
		_title.visible = false
		_title.text = ""
	_fit_font(_mood, step.get("mood", ""), 460.0, 17)


func _fit_font(label: Label, value: String, max_w: float, start_px: int) -> void:
	var font := label.get_theme_font("font")
	var px := start_px
	while px > 14 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > max_w:
		px -= 1
	label.add_theme_font_size_override("font_size", px)
	label.text = value


func _process(delta: float) -> void:
	if _prelude > 0.0:
		_prelude = maxf(0.0, _prelude - delta)
		if _prelude <= 0.0:
			_panel.show()
			_detail.stage(_steps[_at])
		return
	_clock += delta
	var letters := floori(_clock * CPS)
	_words.visible_characters = mini(letters, _keepsake.readable(_words.text.length()))
	if _busy():
		return
	if _words.visible_characters >= _words.text.length():
		_reveal()
	elif _hint.text.is_empty():
		_hint.text = SKIP_HINT


func _reveal() -> void:
	if _complete or not visible:
		return
	set_process(false)
	_words.visible_characters = -1
	_complete = true
	var choices: Array = _steps[_at].get("choices", [])
	if choices.is_empty():
		_hint.text = CONTINUE_HINT
		return
	if choices[0].has("icon_id"):
		_showing_clues = true
		_panel.hide()
		_proof.show()
		var claim: Dictionary = _steps[_at]
		_picker.present(_art, choices, _serial, claim.get("scene_part", ""), claim)
		return
	_hint.text = SINGLE_HINT if choices.size() == 1 else CHOOSE_HINT
	_draw_choices(choices)


func _draw_choices(choices: Array) -> void:
	var font := _hint.get_theme_font("font")
	var captions: Array[String] = []
	var longest := 0.0
	for i in choices.size():
		var caption := "%d　%s" % [i + 1, choices[i].label]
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
		btn.custom_minimum_size.x = maxf(btn.custom_minimum_size.x, width)
		btn.add_theme_font_override("font", font)
		_choices.add_child(btn)
		_style_choice(btn, false)
		_buttons.append(btn)


func _style_choice(button: Button, selected: bool) -> void:
	Ink.style_button(button, selected)
	for state in ["normal", "hover", "pressed"]:
		var fill := button.get_theme_stylebox(state) as StyleBoxFlat
		fill.set_corner_radius_all(9)
		fill.content_margin_left = 20
		fill.content_margin_right = 20
		fill.anti_aliasing = true
		fill.bg_color = Color(fill.bg_color, 0.76)


func _highlight(index: int) -> void:
	if index == _focus:
		return
	_focus = index
	for i in _buttons.size():
		_style_choice(_buttons[i], i == index)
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
	if revision != _serial or not visible or not _complete or _busy():
		return
	var choices: Array = _steps[_at].get("choices", [])
	if index < 0 or index >= choices.size():
		return
	var action: Callable = choices[index].get("action", Callable())
	_close(action)


func advance() -> void:
	if _busy() or not visible:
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
	if not visible or not event.pressed or event.echo or _busy():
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
	elif key in BACK or key in FORWARD or key == KEY_TAB:
		var reverse := key in BACK or (key == KEY_TAB and event.shift_pressed)
		_move_focus(-1 if reverse else 1)
	elif key == KEY_ESCAPE:
		if _showing_clues:
			_picker.unselect()
		else:
			_highlight(-1)
			_hint.text = SINGLE_HINT if _buttons.size() == 1 else CHOOSE_HINT
	elif key in ACCEPT:
		if _showing_clues:
			_picker.confirm(_serial)
		elif _buttons.size() == 1:
			_choose(0, _serial)
		elif _focus >= 0:
			_choose(_focus, _serial)
		else:
			_hint.text = "请先按方向键选定一项，或按数字键直选"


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
		_hint.text = "E / 空格 / 回车确认    ·    数字键直选    ·    Esc 取消选中"


func _input(event: InputEvent) -> void:
	# 双击的第一下可揭示全文。不能让第二下按到刚在光标下出现的选项。
	if not visible or not _complete or (_buttons.is_empty() and not _showing_clues):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
