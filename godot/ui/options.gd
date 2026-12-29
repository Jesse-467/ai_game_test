extends Control
## 卷首与旅途中共用一张偏好页。视图只读取现值，正反切换均由宿主执行并保存。
const Ink = preload("res://ui/ink.gd")
const Preferences = preload("res://app/preferences.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const SettingRow = preload("res://ui/setting_row.gd")
const SCENE = preload("res://ui/scenes/TravelOptions.tscn")
const SETTINGS := {
	"Pace": "pace", "Speech": "speech", "Audio": "audio", "Music": "music", "Effects": "effects",
	"Fullscreen": "fullscreen", "Frames": "frames", "Vsync": "vsync", "Impact": "impact", "Flash": "flash",
}
const COMMANDS := {"Controls": "controls", "Help": "help", "History": "history", "Save": "save", "ReturnTitle": "title"}
const SHORTCUTS := {KEY_H: "help", KEY_Y: "history", KEY_F5: "save"}
const EXPLANATIONS := {
	"pace": "只调整步行快慢。探索当地时，用方向键或 WASD 亲自行走。",
	"speech": "对白和幕间卷文按所选速度展开。选「整句」可直接读到全文。",
	"audio": "同时开关配乐和音效。静音会保留两项音量。",
	"music": "调整配乐音量，不影响招式声、脚步声与环境声。",
	"effects": "调整环境、交锋与操作音效的音量。",
	"fullscreen": "在全屏和窗口之间切换，游戏中也可按 F11。",
	"frames": "选择帧率上限。若已开启垂直同步，实际帧率还受屏幕刷新率限制。",
	"vsync": "开启后可减轻画面撕裂。若操作时感觉迟滞，可尝试关闭。",
	"impact": "减弱或关闭镜头震动，不影响出招和受击的判定。",
	"flash": "觉得亮光刺眼时，可将闪光调柔或关闭。",
	"controls": "对照键盘与手柄的按键，合上后回到这里。",
	"help": "翻看行走、交互与交锋的操作说明。",
	"history": "回看本次旅程中的交谈与提示。返回卷首后，随手记会清空。",
	"save": "记下此刻的行程，保存后仍停留在此处。",
	"title": "保存当前行程，再返回卷首。若保存未成，将继续停在此处。",
}

signal action(key: String)

var _layout: Control
var _keys := PageFocus.new()
var _rows: Dictionary[String, SettingRow] = {}
var _title_mode := false
var _muted := false
var _volume := Vector2i.ZERO
var _gamepad := false
var _tip := ""
var _new_surface := false
var _save_status: Label


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_layout = SCENE.instantiate()
	add_child(_layout)
	_layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_save_status = _layout.get_node("%SaveStatus")
	for row_name: String in SETTINGS:
		var row: SettingRow = _layout.get_node("%" + row_name)
		var key: String = SETTINGS[row_name]
		_rows[key] = row
		row.stepped.connect(_adjust.bind(key))
		row.interested.connect(_describe.bind(key))
	for button_name: String in COMMANDS:
		var key: String = COMMANDS[button_name]
		_wire(_layout.get_node("%" + button_name), key, action.emit.bind(key))
	_wire(_layout.get_node("%Resume"), "resume", hide, true)
	set_title_mode(_title_mode)
	visibility_changed.connect(_surface_changed)
	get_window().size_changed.connect(_display_mode)
	hide()


func set_title_mode(enabled: bool) -> void:
	_title_mode = enabled
	if not is_instance_valid(_layout):
		return
	_layout.get_node("%Title").text = "行旅设置" if enabled else "小憩片刻"
	_layout.get_node("%Shortcuts").visible = not enabled
	_layout.get_node("%ReturnTitle").visible = not enabled
	_save_status.visible = not enabled
	_refresh_shortcuts()


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if is_instance_valid(_layout):
		_refresh_shortcuts()


func _refresh_shortcuts() -> void:
	_layout.get_node("%Controls").text = "按键一览　View" if _gamepad else "按键一览　F1"
	_layout.get_node("%Resume").text = ("返回卷首" if _title_mode else "继续行走") + ("　B" if _gamepad else "　Esc")
	_layout.get_node("%Help").text = "行旅指南　L3" if _gamepad else "行旅指南　H"
	_layout.get_node("%History").text = "回顾　Y"
	_layout.get_node("%Save").text = "记下此行　Menu" if _gamepad else "记下此行　F5"
	_rows.fullscreen.caption = "显示模式" if _gamepad else "显示模式　F11"
	_layout.get_node("%Hint").text = "方向键或 LB / RB 选择　　A 确认　　X 调回上一档" if _gamepad else "方向键或 Tab 选择　　回车确认　　Shift + 回车或右键调回上一档"
	_describe(_tip)


func _wire(button: Button, key: String, command: Callable, primary := false) -> void:
	Ink.style_button(button, primary)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(command)
	button.mouse_entered.connect(_describe.bind(key))
	button.focus_entered.connect(_describe.bind(key))


func _surface_changed() -> void:
	_keys.clear()
	_new_surface = is_visible_in_tree()
	if _new_surface:
		_save_status.text = "修习、交易与战后结算会自动保存。"
		_save_status.add_theme_color_override("font_color", Ink.MUTED)
		_display_mode()
		_describe("")


func record_result(written: bool) -> void:
	if not is_visible_in_tree() or _title_mode:
		return
	_save_status.text = "行程已记下，下回可从卷首续读。" if written else "这次未能记下行程。请暂缓离开，稍后再试。"
	_save_status.add_theme_color_override("font_color", Ink.JADE if written else Ink.RED)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed:
		_keys.clear()
		if event.button_index == MOUSE_BUTTON_LEFT:
			# 只挡打开面板的第二击。之后的连续点击要能逐档调节音量。
			if _new_surface and event.double_click:
				get_viewport().set_input_as_handled()
			_new_surface = false
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		_display_mode.call_deferred()


func on_key(event: InputEventKey) -> void:
	if not is_visible_in_tree() or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		hide()
		return
	if not _title_mode and SHORTCUTS.has(event.keycode):
		action.emit(SHORTCUTS[event.keycode])
		return
	if event.shift_pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		var active: String = SETTINGS.get(_keys.current_name(), "")
		if not active.is_empty() and _rows[active].cycling:
			_adjust(true, active)
		elif not _keys.active():
			_keys.restore(_layout, "Pace")
		# X 与 Shift+回车专用于反向调节，绝不触发保存、退游等单向动作。
		return
	_keys.handle(_layout, event, "Pace")


func _adjust(backwards: bool, key: String) -> void:
	_describe(key)
	action.emit(key + "_prev" if backwards else key)
	if key == "fullscreen":
		_display_mode.call_deferred()


func _describe(key: String) -> void:
	_tip = key
	var text: String = EXPLANATIONS.get(key, "")
	if _gamepad and key == "fullscreen":
		text = "在全屏和窗口之间切换。"
	elif _gamepad and key == "pace":
		text = "只调整步行快慢。探索当地时，用左摇杆或方向键亲自行走。"
	if key == "audio" and not _muted and _volume == Vector2i.ZERO:
		text = "声音已开，配乐与音效都调到了零。调高任意一项即可听见。"
	elif _muted and key in ["music", "effects"]:
		text = "游戏声音已关。仍可预调音量，重新开启声音后生效。"
	elif key in ["music", "effects"]:
		text += "　各档循环，最高一档之后回到零。"
	if text.is_empty():
		text = "可先调好声音、文字与画面，再踏入江湖。" if _title_mode else "选「回顾」翻看近来的交谈，选「行旅指南」查阅江湖门道。"
	_layout.get_node("%Remark").text = text


func _display_mode() -> void:
	if is_visible_in_tree():
		var full := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
		_rows.fullscreen.display("全屏" if full else "窗口")


func set_sound(muted: bool) -> void:
	_muted = muted
	_display_sound()


func _display_sound() -> void:
	_rows.audio.display("关" if _muted else "开", Ink.MUTED if _muted else Ink.JADE)
	_rows.music.display_volume(_volume.x, _muted)
	_rows.effects.display_volume(_volume.y, _muted)
	_describe(_tip)


func set_controls(preferences: Preferences) -> void:
	_rows.impact.display(Preferences.SHAKE_LABELS[preferences.impact])
	_rows.pace.display(Preferences.LABELS[preferences.pace])
	_rows.speech.display(Preferences.SPEECH_LABELS[preferences.speech])
	_rows.flash.display(Preferences.FLASH_LABELS[preferences.flash])
	_rows.frames.display("%d 帧" % preferences.limit)
	_rows.vsync.display("开" if preferences.sync else "关", Ink.JADE if preferences.sync else Ink.MUTED)
	_volume = Vector2i(preferences.music, preferences.effects)
	_display_sound()
