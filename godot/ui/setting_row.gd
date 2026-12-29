@tool
extends Button
## 一行只占一个键盘焦点。左右小箭头与整行点击都交给同一偏好指令。
const Ink = preload("res://ui/ink.gd")

signal stepped(backwards: bool)
signal interested

@export var caption := "行走步速":
	set(value):
		caption = value
		if is_node_ready():
			%Caption.text = caption
@export var sample := "常步":
	set(value):
		sample = value
		if is_node_ready() and Engine.is_editor_hint():
			%Value.text = sample
@export var cycling := true:
	set(value):
		cycling = value
		if is_node_ready():
			_show_arrows()


func _ready() -> void:
	%Caption.text = caption
	%Value.text = sample
	_show_arrows()
	if Engine.is_editor_hint():
		return
	pressed.connect(stepped.emit.bind(false))
	mouse_entered.connect(interested.emit)
	focus_entered.connect(interested.emit)
	for arrow: Button in [%Previous, %Next]:
		arrow.pressed.connect(stepped.emit.bind(arrow == %Previous))
		arrow.mouse_entered.connect(interested.emit)
		arrow.gui_input.connect(_reverse)
	gui_input.connect(_reverse)


func display(value: String, accent := Ink.GOLD) -> void:
	%Value.text = value
	%Value.add_theme_color_override("font_color", accent)


func display_volume(percent: int, muted: bool) -> void:
	display("%d%%" % percent, Ink.MUTED if muted or percent == 0 else Ink.GOLD)
	%Level.visible = true
	%Level.value = percent
	%Level.modulate.a = 0.48 if muted else 1.0


func _show_arrows() -> void:
	%Previous.visible = cycling
	%Next.visible = cycling


func _reverse(event: InputEvent) -> void:
	if cycling and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		stepped.emit(true)
