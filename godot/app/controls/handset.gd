extends RefCounted
## 只接当前操作者的物理手柄。连续采样仅限行走、调焦与浏览，所有确认和出招只认按下沿。
const Bindings = preload("res://app/controls/bindings.gd")
const DEAD_ZONE := 0.26
const NAV_BEGIN := 0.60
const NAV_END := 0.36
const PRESS := 0.70
const RELEASE := 0.32
const FIRST_REPEAT := 0.39
const REPEAT := 0.11
const DPAD := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]

signal command(key: int)
signal zoom(step: int)
signal changed(enabled: bool)

var device := -1
var _context := ""
var _left := false
var _right := false
var _wait_center := false
var _axis := KEY_NONE
var _delay := 0.0
var _zoom_step := 0
var _zoom_delay := 0.0


func release() -> void:
	if device == -1:
		return
	device = -1
	_left = false
	_right = false
	_context = ""
	changed.emit(false)


func _claim(id: int) -> void:
	if device == id:
		return
	var entering := device == -1
	device = id
	_left = _trigger(JOY_AXIS_TRIGGER_LEFT) >= PRESS
	_right = _trigger(JOY_AXIS_TRIGGER_RIGHT) >= PRESS
	_context = ""
	if entering:
		changed.emit(true)


func _trigger(axis: JoyAxis) -> float:
	return Input.get_joy_axis(device, axis)


func _direction() -> Vector2:
	var x := int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT))
	var y := int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP))
	if x != 0 or y != 0:
		return Vector2(x, y).normalized()
	return Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))


func movement() -> Vector2:
	if device == -1 or _context != "walk" or _wait_center:
		return Vector2.ZERO
	var stick := _direction()
	var strength := clampf((stick.length() - DEAD_ZONE) / (1.0 - DEAD_ZONE), 0.0, 1.0)
	return stick.normalized() * strength


func _enter(context: String) -> void:
	if _context == context:
		return
	# 合卷时仍按着的方向不能把人带进另一个地点，或选中下一个界面的按钮。
	_wait_center = not _context.is_empty() and _direction().length() > DEAD_ZONE
	_context = context
	_axis = KEY_NONE
	_zoom_step = 0
	_delay = 0.0
	_zoom_delay = 0.0


func button(event: InputEventJoypadButton, context: String) -> void:
	if not event.pressed:
		if event.device == device and event.button_index in DPAD and _direction().is_zero_approx():
			_axis = KEY_NONE
			_wait_center = false
		return
	_claim(event.device)
	_enter(context)
	var id: int = event.button_index
	if id == JOY_BUTTON_BACK:
		command.emit(KEY_F1)
		return
	if id in DPAD:
		# 方向按下时立刻处理一次，避免低帧率下快速点按在两帧之间丢失。
		if context != "walk":
			_navigate(_direction(), 0.0)
		return
	if context == "walk" and (_left or _right):
		id += Bindings.WITH_LT if _left else Bindings.WITH_RT
	_send(id)


func motion(event: InputEventJoypadMotion, context: String) -> void:
	var trigger := event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
	if event.axis == JOY_AXIS_RIGHT_X or (event.axis == JOY_AXIS_RIGHT_Y and context != "walk"):
		return
	if event.device != device:
		var threshold := DEAD_ZONE if context == "walk" and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] else NAV_BEGIN
		if (event.axis_value if trigger else absf(event.axis_value)) < (PRESS if trigger else threshold):
			return
		_claim(event.device)
		if trigger and event.axis == JOY_AXIS_TRIGGER_LEFT:
			_left = false
		elif trigger:
			_right = false
	_enter(context)
	if not trigger:
		return
	var left := event.axis == JOY_AXIS_TRIGGER_LEFT
	var down := _left if left else _right
	var active := event.axis_value > RELEASE if down else event.axis_value >= PRESS
	if left:
		_left = active
	else:
		_right = active
	if active and not down and context != "walk":
		_send(Bindings.LT if left else Bindings.RT)


func _send(id: int) -> void:
	var key := Bindings.command(_context, id)
	if key != KEY_NONE:
		command.emit(key)


func refresh_axes() -> void:
	# 键位表或失焦时的松键由系统接收，恢复后以实物状态重新设闩。
	if device == -1:
		return
	_left = _trigger(JOY_AXIS_TRIGGER_LEFT) > RELEASE
	_right = _trigger(JOY_AXIS_TRIGGER_RIGHT) > RELEASE
	_wait_center = _direction().length() > DEAD_ZONE
	_axis = KEY_NONE


func advance(context: String, delta: float) -> void:
	if device == -1:
		return
	_enter(context)
	var aim := _direction()
	if _wait_center:
		if aim.length() <= DEAD_ZONE:
			_wait_center = false
		return
	if context == "walk":
		var y := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		var step := -signi(roundi(y)) if absf(y) >= NAV_BEGIN else 0
		_zoom_delay -= delta
		if step != 0 and (step != _zoom_step or _zoom_delay <= 0.0):
			zoom.emit(step)
			_zoom_delay = 0.16
		_zoom_step = step
	elif context != "staging":
		_navigate(aim, delta)


func _navigate(aim: Vector2, delta: float) -> void:
	if _wait_center:
		return
	if aim.length() < NAV_END:
		_axis = KEY_NONE
		return
	if aim.length() < NAV_BEGIN:
		return
	var key := KEY_NONE
	if absf(aim.x) > absf(aim.y):
		key = KEY_RIGHT if aim.x > 0 else KEY_LEFT
	else:
		key = KEY_DOWN if aim.y > 0 else KEY_UP
	_delay -= delta
	if key == _axis and _delay > 0.0:
		return
	_delay = REPEAT if key == _axis else FIRST_REPEAT
	_axis = key
	command.emit(key)
