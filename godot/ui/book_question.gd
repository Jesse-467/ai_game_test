extends ColorRect
## 重开、舍下未了事项、放弃补记均需主动选中右侧动作。仅持有界面焦点。
const Ink = preload("res://ui/ink.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")

signal approved
signal cancelled

var _keys := PageFocus.new()
var _gamepad := false
var _cancel_text := ""


func _ready() -> void:
	%Heading.add_theme_font_override("font", Ink.heading())
	for button: Button in [%Cancel, %Restart]:
		Ink.style_button(button, button == %Cancel)
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	%Cancel.pressed.connect(_resolve.bind(false))
	%Restart.pressed.connect(_resolve.bind(true))
	visibility_changed.connect(_keys.clear)
	hide()


func ask(heading: String, subject: String, warning: String, cancel: String, accept: String) -> void:
	%Heading.text = heading
	%Subject.text = subject
	%Subject.visible = not subject.is_empty()
	%Notice.text = warning
	_cancel_text = cancel
	_label_cancel()
	%Restart.text = accept
	show()
	_keys.restore(self, "Cancel")


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if is_visible_in_tree():
		_label_cancel()


func _label_cancel() -> void:
	%Cancel.text = _cancel_text + ("　B" if _gamepad else "　Esc")


func on_key(event: InputEventKey) -> void:
	if not is_visible_in_tree() or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		_resolve(false)
	else:
		_keys.handle(self, event, "Cancel")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		_resolve(false)


func _resolve(accepted: bool) -> void:
	if not is_visible_in_tree():
		return
	hide()
	if accepted:
		approved.emit()
	else:
		cancelled.emit()
