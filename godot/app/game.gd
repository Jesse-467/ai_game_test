extends Control
## Process-lifetime resources. The title owns no world state and each
## expedition is released as a unit when the player returns to the title.
const Rules = preload("res://core/rules.gd")
const Saves = preload("res://persistence/saves.gd")
const Art = preload("res://art/art_library.gd")
const Sounds = preload("res://audio/sounds.gd")
const Toasts = preload("res://ui/toasts.gd")
const Ink = preload("res://ui/ink.gd")
const Campaign = preload("res://app/campaign.gd")
const Recording = preload("res://app/recording.gd")
const Preferences = preload("res://app/preferences.gd")
const Bindings = preload("res://app/controls/bindings.gd")
const Handset = preload("res://app/controls/handset.gd")
const ControlSheet = preload("res://ui/control_sheet.gd")
const SHEET := preload("res://ui/scenes/ControlSheet.tscn")

var rules := Rules.new()
var saves := Saves.new(rules)
var art := Art.new()
var preferences := Preferences.new()
var audio: Sounds
var notices: Toasts
var using_gamepad := false
var handset := Handset.new()
var _sheet: ControlSheet
var _saved: Dictionary = {}
var _campaign: Campaign
var _suppress_double := false
var _away := false


func _ready() -> void:
	set_process(false)
	theme = Ink.make_theme()
	# Offline title capture never processes input or touches the active save.
	if Recording.plates_only():
		set_process_input(false)
		Recording.isolate(get_window())
		$Frontispiece.present({}, rules.db)
		Recording.front_matter(self, art, preferences)
		return
	preferences.restore()
	audio = Sounds.new()
	audio.set_mix(preferences.music, preferences.effects, preferences.muted)
	notices = Toasts.new()
	audio.name = "Sounds"
	add_child(audio)
	add_child(notices)
	_sheet = SHEET.instantiate()
	add_child(_sheet)
	_sheet.returned.connect(_sheet_closed)
	handset.changed.connect(_input_changed)
	handset.command.connect(_handset_command)
	handset.zoom.connect(_zoom)
	Input.joy_connection_changed.connect(_joy_changed)
	get_window().focus_exited.connect(_leave_window)
	get_window().focus_entered.connect(_return_window)
	preferences.write_failed.connect(notices.send.bind("本次调整已生效，未能记住设置。"))
	notices.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notices.z_index = 70
	$Frontispiece.notice.connect(notices.send)
	$Frontispiece.clicked.connect(audio.play.bind("click"))
	$Frontispiece.new_game.connect(_launch.bind(false))
	$Frontispiece.continue_game.connect(_launch.bind(true))
	$Frontispiece.abandoned.connect(get_tree().quit)
	$Frontispiece.setting.connect(_title_setting)
	_title()


func _title() -> void:
	notices.dismiss_all()
	if is_instance_valid(_campaign):
		_campaign.hide()
		audio.reset_music()
		_campaign.queue_free()
		_campaign = null
	_saved = saves.load_game()
	$Frontispiece.present(_saved, rules.db, saves.recovered, not saves.last_error.is_empty())
	$Frontispiece.set_preferences(preferences, audio.muted)
	if saves.recovered:
		notices.send("已找到可续读的备份。")
	elif not saves.last_error.is_empty():
		push_warning(saves.last_error)
		notices.send("旧卷未能读出，原有记录仍会保留。")


func _title_setting(key: String) -> void:
	if not $Frontispiece.visible:
		return
	if key == "controls":
		show_controls()
		return
	if key == "fullscreen":
		toggle_fullscreen()
	else:
		adjust_option(key)
	$Frontispiece.set_preferences(preferences, audio.muted)


## 所有入口共用同一份本机偏好。先更新音量再响按键声，静音时不播放。
func adjust_option(key: String) -> bool:
	if not Preferences.accepts(key):
		return false
	preferences.change(key)
	if key.trim_suffix("_prev") in ["music", "effects", "audio"]:
		audio.set_mix(preferences.music, preferences.effects, preferences.muted)
	audio.play("click")
	return true


func _launch(resuming: bool) -> void:
	if _campaign or not $Frontispiece.visible:
		return
	audio.play("arrayActivate")
	notices.dismiss_all()
	var state := _saved if resuming else rules.fresh_state()
	_campaign = Campaign.new()
	_campaign.name = "Campaign"
	add_child(_campaign)
	# GUI 拾取依场景树顺序，绘制层级本身不能挡住下面的按键。
	move_child(_sheet, -1)
	_campaign.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_campaign.return_to_title.connect(_title)
	$Frontispiece.hide()
	_campaign.begin(self, state, resuming)
	if resuming and not saves.skill_notice.is_empty():
		notices.send(saves.skill_notice)


func _input(event: InputEvent) -> void:
	if _away:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if not get_window().has_focus():
			return
		if event is InputEventJoypadButton:
			handset.button(event, _context())
		else:
			handset.motion(event, _context())
		return
	if using_gamepad and _is_desktop_input(event):
		handset.release()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var blocked: bool = _suppress_double and event.double_click
		_suppress_double = false
		if blocked or (_campaign and _campaign.block_return_click(event)):
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed:
		return
	if event.echo:
		# 物理按键仍由行走层连续读取。长按的重复事件不可再传给新窗口的默认焦点。
		get_viewport().set_input_as_handled()
		return
	if not event.alt_pressed and not event.meta_pressed and not event.ctrl_pressed:
		_dispatch(event)
	get_viewport().set_input_as_handled()


func _dispatch(event: InputEventKey) -> void:
	if event.keycode == KEY_F1:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			show_controls()
	elif event.keycode == KEY_F11:
		toggle_fullscreen()
	elif $Frontispiece.visible:
		$Frontispiece.on_key(event)
	elif _campaign:
		_campaign.on_key(event)


func show_controls() -> void:
	if _sheet.visible or get_tree().paused:
		return
	_sheet.present(_context(), art.icon_for("records"))
	_cover_controls(true)


func _cover_controls(open: bool) -> void:
	if _campaign:
		_campaign.set_sheet_open(open)
	else:
		$Frontispiece.set_sheet_open(open)


func _context() -> String:
	if _campaign:
		return _campaign.control_context()
	match $Frontispiece.context_hint():
		"设置": return "title_options"
		"确认": return "confirm"
	return "title"


func _sheet_closed(context: String, action: int) -> void:
	_cover_controls(false)
	_suppress_double = true
	handset.refresh_axes()
	if _campaign:
		_campaign.world.clear_held_movement()
	if action != KEY_NONE and context == _context():
		_dispatch(Bindings.key_event(action))


func _is_desktop_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		return event.relative.length_squared() > 9.0
	if event is InputEventMouseButton:
		return event.pressed
	return event is InputEventKey and event.pressed and not event.echo


func _input_changed(enabled: bool) -> void:
	using_gamepad = enabled
	set_process(enabled)
	$Frontispiece.set_gamepad(enabled)
	if _campaign:
		_campaign.set_gamepad(enabled)


func _joy_changed(id: int, connected: bool) -> void:
	if not connected and id == handset.device:
		handset.release()
		notices.send("手柄已断开，键盘和鼠标可继续使用。")


## 切到别的窗口时冻结交锋、巡哨和追兵倒计时。已经翻开的按键页自行持有暂停。
func _leave_window() -> void:
	handset.release()
	if _campaign and not get_tree().paused:
		_away = true
		get_tree().paused = true


func _return_window() -> void:
	if not _away:
		return
	_away = false
	if _campaign:
		_campaign.world.clear_held_movement()
	get_tree().paused = false


func _process(delta: float) -> void:
	handset.advance(_context(), delta)


func _handset_command(key: int) -> void:
	_dispatch(Bindings.key_event(key))


func _zoom(step: int) -> void:
	if _campaign and not _campaign.world.paused:
		_campaign.world.camera.scroll(step)


func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
