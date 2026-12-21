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

var rules := Rules.new()
var saves := Saves.new(rules)
var art := Art.new()
var preferences := Preferences.new()
var audio: Sounds
var notices: Toasts
var _saved: Dictionary = {}
var _campaign: Campaign


func _ready() -> void:
	theme = Ink.make_theme()
	# Offline title capture never processes input or touches the active save.
	if Recording.plates_only():
		set_process_input(false)
		Recording.isolate(get_window())
		$Frontispiece.present({}, rules.db)
		return
	preferences.restore()
	audio = Sounds.new()
	notices = Toasts.new()
	audio.name = "Sounds"
	add_child(audio)
	add_child(notices)
	notices.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notices.z_index = 70
	$Frontispiece.notice.connect(notices.send)
	$Frontispiece.clicked.connect(audio.play.bind("click"))
	$Frontispiece.new_game.connect(_launch.bind(false))
	$Frontispiece.continue_game.connect(_launch.bind(true))
	$Frontispiece.abandoned.connect(get_tree().quit)
	_title()


func _title() -> void:
	notices.dismiss_all()
	if is_instance_valid(_campaign):
		_campaign.hide()
		audio.reset_music()
		_campaign.queue_free()
		_campaign = null
	_saved = saves.load_game()
	$Frontispiece.present(_saved, rules.db)
	if saves.recovered:
		notices.send("主卷受损，已找到可用的备份。可选择「再续前缘」。")
	elif not saves.last_error.is_empty():
		push_warning(saves.last_error)
		notices.send("旧卷未能读出，原有记录仍会保留。")


func _launch(resuming: bool) -> void:
	if _campaign or not $Frontispiece.visible:
		return
	audio.play("arrayActivate")
	notices.dismiss_all()
	var state := _saved if resuming else rules.fresh_state()
	_campaign = Campaign.new()
	_campaign.name = "Campaign"
	add_child(_campaign)
	_campaign.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_campaign.return_to_title.connect(_title)
	$Frontispiece.hide()
	_campaign.begin(self, state, resuming)
	if resuming and not saves.skill_notice.is_empty():
		notices.send(saves.skill_notice)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _campaign and _campaign.block_return_click(event):
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed:
		return
	if event.echo:
		# 物理按键仍由行走层连续读取。长按的重复事件不可再传给新窗口的默认焦点。
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_F11:
		toggle_fullscreen()
	elif $Frontispiece.visible:
		$Frontispiece.on_key(event)
	elif _campaign:
		_campaign.on_key(event)
	get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
