extends Control
## 卷首只读取宿主传来的行程摘要。所有重开、续读和偏好写入都由宿主决定。
const Ink = preload("res://ui/ink.gd")
const Seasons = preload("res://core/seasons.gd")
const Regions = preload("res://core/region_catalog.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const Preferences = preload("res://app/preferences.gd")
const Options = preload("res://ui/options.gd")
const Question = preload("res://ui/book_question.gd")
const Text = preload("res://ui/chapter_text.gd")

signal new_game
signal continue_game
signal abandoned
signal notice(text: String)
signal clicked
signal setting(key: String)

@onready var _confirm: Question = $RestartQuestion
@onready var _options: Options = $Options
@onready var _continue: Button = %Continue
@onready var _new: Button = %NewCampaign
@onready var _first_date: String = %Date.text
@onready var _origin: String = %Identity.text
@onready var _biography: String = %Biography.text
var _has_save := false
var _unreadable := false
var _gamepad := false
var _sheet_open := false
var _keys := PageFocus.new()


func _ready() -> void:
	for caption: Label in [%Date, %Acts, %Identity, %Biography, %SaveInfo, %Hint]:
		caption.add_theme_constant_override("outline_size", 4)
		caption.add_theme_color_override("font_outline_color", Color("10191fda"))
	for button: Button in [%Settings, %Controls, %Exit, _continue, _new]:
		Ink.style_button(button, button == _new)
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for secondary: Button in [%Settings, %Controls, %Exit]:
		secondary.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	%Settings.pressed.connect(_open_options)
	%Controls.pressed.connect(_open_controls)
	%Exit.pressed.connect(abandoned.emit)
	_continue.pressed.connect(_resume)
	_new.pressed.connect(_start)
	_options.set_title_mode(true)
	_options.action.connect(setting.emit)
	_options.visibility_changed.connect(_options_changed)
	_confirm.approved.connect(new_game.emit)
	_confirm.cancelled.connect(_cancel_restart)
	_confirm.visibility_changed.connect(_compose)
	visibility_changed.connect(_keys.clear)


func present(saved: Dictionary, db: Dictionary, recovered := false, unreadable := false) -> void:
	_confirm.hide()
	_options.hide()
	_keys.clear()
	_has_save = not saved.is_empty()
	_unreadable = not _has_save and unreadable
	_continue.visible = _has_save
	%SaveInfo.visible = recovered or _unreadable
	%SaveInfo.text = "旧卷暂时无法续读。若要保留旧行程，请先别重开。" if _unreadable else "此行将从备份续读。"
	%SaveInfo.add_theme_color_override("font_color", Ink.RED if _unreadable else Ink.GOLD)
	Ink.style_button(_continue, _has_save)
	Ink.style_button(_new, not _has_save)
	_new.text = "另启新程" if _has_save else "踏入江湖"
	if _has_save:
		_describe_journey(saved, db)
	else:
		%Date.text = _first_date
		%Identity.text = _origin
		%Biography.text = _biography
	%Identity.add_theme_font_size_override("font_size", 25 if %Identity.text.length() > 12 else 29)
	_compose()
	_hint()
	show()


func _describe_journey(saved: Dictionary, db: Dictionary) -> void:
	var ending: String = saved.get("endingId", "")
	var finished := Text.ENDINGS.has(ending)
	_continue.text = "重读终卷" if finished else "再续前缘"
	%Date.text = Seasons.current_era(saved).replace("·", "　·　")
	%Identity.text = "终卷 · " + Text.ENDINGS[ending][0] if finished else Text.season_title(saved)
	var location: Dictionary = db.MAPS.get(saved.currentMapId, {})
	var where := Regions.display_name(location, saved)
	if finished:
		where = "此行已封卷，可重读九年往事"
	elif Seasons.is_scroll(saved):
		where = "启程途中　·　续读行卷"
	elif saved.has("pendingStory"):
		where += "　·　有事待续"
	%Biography.text = "%s\n同行 %d 人　·　修为 %d" % [where, saved.party.size(), saved.exp]


func set_preferences(preferences: Preferences, muted: bool) -> void:
	_options.set_controls(preferences)
	_options.set_sound(muted)


## 按键表、设置和确认只叠一层文字。保留各自选中项和卷首的河面、飘雪与衣摆。
func set_sheet_open(value: bool) -> void:
	_sheet_open = value
	_compose()


func _compose() -> void:
	$SafeArea.modulate.a = 0.0 if _sheet_open or _options.visible or _confirm.visible else 1.0
	_options.modulate.a = 0.0 if _sheet_open else 1.0
	_confirm.modulate.a = 0.0 if _sheet_open else 1.0


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	_options.set_gamepad(enabled)
	_confirm.set_gamepad(enabled)
	_hint()


func context_hint() -> String:
	if _options.visible:
		return "设置"
	return "确认" if _confirm.visible else "卷首"


func _hint() -> void:
	var opening := _continue.text if _has_save else _new.text
	if _gamepad:
		%Hint.text = "方向键选择　　A 确认　　LB / RB 换项　　View 按键"
	elif _keys.active():
		%Hint.text = "方向键或 Tab 选择　　Enter 确认　　F1 按键　　F11 全屏"
	else:
		%Hint.text = "Enter %s　　Tab 选择　　F1 按键　　F11 全屏" % opening


func on_key(event: InputEventKey) -> void:
	if _sheet_open or not is_visible_in_tree() or not event.pressed or event.echo:
		return
	if _confirm.visible:
		_confirm.on_key(event)
		return
	if _options.visible:
		_options.on_key(event)
		return
	if event.keycode == KEY_ESCAPE:
		_keys.clear()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not _keys.active():
		if _has_save:
			_resume()
		else:
			_start()
	else:
		_keys.handle(%Actions, event, "Continue" if _has_save else "NewCampaign")
	_hint()


func _input(event: InputEvent) -> void:
	if _sheet_open or not is_visible_in_tree() or _options.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		_keys.clear()
		_hint()
		# 刚从小憩页、终卷或重开确认返回时，第二下不能落到新按钮上。
		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			get_viewport().set_input_as_handled()


func _open_options() -> void:
	clicked.emit()
	_keys.clear()
	_options.show()


func _open_controls() -> void:
	_keys.restore(%Actions, "Controls")
	_hint()
	setting.emit("controls")


func _options_changed() -> void:
	_compose()
	if not _options.visible and is_visible_in_tree():
		_keys.restore(%Actions, "Settings")
		_hint()


func _resume() -> void:
	if _has_save and not _confirm.visible and not _options.visible:
		continue_game.emit()


func _start() -> void:
	if not _has_save and not _unreadable:
		new_game.emit()
		return
	clicked.emit()
	_keys.clear()
	var subject := "旧卷未能读出" if _unreadable else "%s　·　%s" % [%Identity.text, %Date.text]
	var warning := "新行程保存后将替换当前进度，下次续读会从新旅程开始。"
	if _unreadable:
		warning = "若想恢复原来的行程，请暂缓启程。另启新程后，旧卷可能无法直接续读。"
	_confirm.ask("重入江湖", subject, warning, "暂且作罢", "重开序章")


func _cancel_restart() -> void:
	_keys.restore(%Actions, "NewCampaign")
	_hint()
	notice.emit("原有行程未动。")
