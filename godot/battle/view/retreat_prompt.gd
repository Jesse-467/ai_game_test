extends CenterContainer
## 只有交锋中途撤回需要确认。沿用战场的暂停机制，合卷后从原拍继续。
const Ink = preload("res://ui/ink.gd")
const Style = preload("res://battle/view/command_style.gd")
const Rules = preload("res://battle/rules.gd")

signal dismissed
signal confirmed

var _withdraw := false


func setup(host, _rules: Rules) -> void:
	%Letter.add_theme_stylebox_override("panel", Style.paper(0.86, 24))
	Style.headline(%Title, host.heading_font)
	%Place.add_theme_color_override("font_color", Ink.JADE)
	%Hint.add_theme_color_override("font_color", Ink.MUTED)
	Style.bind_action(%Stay, dismissed.emit, true)
	Style.bind_action(%Withdraw, confirmed.emit)


func set_gamepad(enabled: bool) -> void:
	%Hint.text = "左右选择    ·    A 确认    ·    B 继续交锋" if enabled else "左右选择    ·    回车确认    ·    Esc 继续交锋"


func open(rules: Rules) -> void:
	%Place.text = "%s   ·   第 %d 回合" % [rules.encounter.title, rules.round_no]
	var note := "撤回后须从头交锋。战备保留，本场不计战果。"
	if rules.tactics.alarm_raised:
		note += "\n巡哨已鸣锣，撤回也无法消除警报。"
	%Message.text = note
	_choose(false)
	show()


func _choose(withdraw: bool) -> void:
	_withdraw = withdraw
	Style.style(%Stay, not _withdraw)
	Style.style(%Withdraw, _withdraw)
	%Stay.text = "继续交锋" if _withdraw else "◇  继续交锋"
	%Withdraw.text = "◇  撤回休整" if _withdraw else "撤回休整"


func on_key(key: Key) -> void:
	match key:
		KEY_ESCAPE:
			dismissed.emit()
		KEY_LEFT, KEY_UP:
			_choose(false)
		KEY_RIGHT, KEY_DOWN:
			_choose(true)
		KEY_TAB:
			_choose(not _withdraw)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if _withdraw:
				confirmed.emit()
			else:
				dismissed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not %Letter.get_global_rect().has_point(get_global_mouse_position()):
			dismissed.emit()


func _draw() -> void:
	Style.wash(self, Rect2(Vector2.ZERO, size), Color("07111754"), Color("0c191eb0"))
