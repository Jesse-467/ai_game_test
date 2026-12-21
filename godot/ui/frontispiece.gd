extends Control
## 卷首保留独立的衣摆、流水与飞雪层。这里只接续档、身世入口和重开确认，不访问存档文件。

const Ink = preload("res://ui/ink.gd")
const Ornament = preload("res://ui/ornament.gd")
const Seasons = preload("res://core/seasons.gd")
const Regions = preload("res://core/region_catalog.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")

signal new_game
signal continue_game
signal abandoned
signal notice(text: String)
signal clicked

@onready var _confirm: Control = $RestartQuestion
@onready var _continue: Button = %Continue
@onready var _new: Button = %NewCampaign
@onready var _save_info: Label = %SaveInfo
@onready var _hint: Label = %Hint
var _has_save := false
var _keys := PageFocus.new()


func _ready() -> void:
	for caption in [%Identity, %Biography, _save_info, _hint]:
		caption.add_theme_constant_override("outline_size", 4)
		caption.add_theme_color_override("font_outline_color", Color("10191fda"))
	for btn in [%General, %Wanderer, %Exit, _continue, _new]:
		Ink.style_button(btn, btn == _new)
		btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for locked in [%General, %Wanderer]:
		locked.add_theme_color_override("font_color", Color("c1b7a0"))
		locked.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		locked.pressed.connect(_inspect.bind(locked))
	%Exit.pressed.connect(abandoned.emit)
	_continue.pressed.connect(_resume)
	_new.pressed.connect(_start)
	_confirmation()
	visibility_changed.connect(_keys.clear)
	_confirm.visibility_changed.connect(_keys.clear)


func present(saved: Dictionary, db: Dictionary) -> void:
	_keys.clear()
	_has_save = not saved.is_empty()
	_continue.visible = _has_save
	_save_info.text = ""
	_hint.text = "方向键选择　 Enter  确认　 F11  全屏"
	if _has_save:
		var date := Seasons.current_era(saved)
		var location: Dictionary = db.MAPS.get(saved.currentMapId, {})
		var where := Regions.display_region(location, saved) if not location.is_empty() else ""
		if Seasons.is_scroll(saved):
			where = "启程途中"
		_save_info.text = "%s　·　%s　·　同行 %d 人　·　修为 %d" % [date, where, saved.party.size(), saved.exp]
	_confirm.hide()
	show()


func on_key(event: InputEventKey) -> void:
	if not visible or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if _confirm.visible:
			_cancel_restart(true)
		else:
			_keys.clear()
	elif _confirm.visible:
		_keys.handle(_confirm, event, "Cancel")
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not _keys.active():
		if _has_save:
			_resume()
		else:
			_start()
	else:
		_keys.handle(self, event, "Continue" if _has_save else "NewCampaign")


func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed:
		_keys.clear()
		# 卷首所有动作均为单击。刚从小憩页、终卷或重开确认返回时，第二下不能落到新按钮上。
		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			get_viewport().set_input_as_handled()


func _inspect(locked: Button) -> void:
	clicked.emit()
	var identity := locked.text.get_slice("·", 1).strip_edges()
	notice.emit("「%s」尚未开放。此行从「游侠剑客传人」启程。" % identity)


func _resume() -> void:
	if _has_save and not _confirm.visible:
		continue_game.emit()


func _start() -> void:
	if _has_save:
		clicked.emit()
		var keyboard := _keys.active()
		_confirm.show()
		if keyboard:
			_keys.restore(_confirm, "Cancel")
	else:
		new_game.emit()


func _cancel_restart(escape := false) -> void:
	var keyboard := escape or _keys.active()
	_confirm.hide()
	if keyboard and is_visible_in_tree():
		_keys.restore(self, "NewCampaign")


func _confirmation() -> void:
	var frame: PanelContainer = _confirm.get_node("%Frame")
	frame.add_theme_stylebox_override("panel", Ink.box(Color("0c1e29ed"), Ink.GOLD, 1, 18))
	Ornament.attach(frame)
	var heading: Label = _confirm.get_node("%Heading")
	heading.add_theme_font_override("font", Ink.heading())
	var cancel: Button = _confirm.get_node("%Cancel")
	var restart: Button = _confirm.get_node("%Restart")
	for b in [cancel, restart]:
		Ink.style_button(b, b == restart)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	cancel.pressed.connect(_cancel_restart)
	restart.pressed.connect(new_game.emit)
	_confirm.hide()
