extends Control
## 本机偏好由宿主保存，此处只显示当前值并转交操作。
const Ink = preload("res://ui/ink.gd")
const Preferences = preload("res://app/preferences.gd")
const Frame = preload("res://ui/ornament.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const SCENE = preload("res://ui/scenes/TravelOptions.tscn")
const COMMANDS := {
	"Pace": "pace", "Frames": "frames", "Vsync": "vsync", "Impact": "impact",
	"Audio": "audio", "Fullscreen": "fullscreen", "ReturnTitle": "title"
}

signal action(key: String)

var _layout: Control
var _keys := PageFocus.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_layout = SCENE.instantiate()
	add_child(_layout)
	_layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel: PanelContainer = _layout.get_node("%Frame")
	panel.add_theme_stylebox_override("panel", Ink.box(Color("101e27e5"), Ink.GOLD, 1, 18))
	Frame.attach(panel)
	var title: Label = _layout.get_node("%Title")
	title.add_theme_font_override("font", Ink.heading())
	for name_key in COMMANDS:
		_wire(_layout.get_node("%" + name_key), action.emit.bind(COMMANDS[name_key]))
	_wire(_layout.get_node("%Resume"), hide, true)
	visibility_changed.connect(_keys.clear)
	_layout.get_node("%Pace").tooltip_text = "调整行走速度，不影响战斗与演出。"
	_layout.get_node("%Vsync").tooltip_text = "开启后可减少画面撕裂，帧率也会受到屏幕刷新率的限制。"
	_layout.get_node("%Frames").tooltip_text = "可在 120、144、165 与 240 帧之间切换。"
	hide()


func on_key(event: InputEventKey) -> void:
	if visible:
		_keys.handle(_layout, event, "Pace")


func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed:
		_keys.clear()


func _wire(button: Button, command: Callable, primary := false) -> void:
	Ink.style_button(button, primary)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(command)


func set_sound(muted: bool) -> void:
	_layout.get_node("%Audio").text = "开启声音" if muted else "关闭声音"


func set_controls(preferences: Preferences) -> void:
	_layout.get_node("%Impact").text = "镜头震动　" + Preferences.SHAKE_LABELS[preferences.impact]
	_layout.get_node("%Pace").text = "步速　" + Preferences.LABELS[preferences.pace]
	_layout.get_node("%Frames").text = "帧率上限　%d" % preferences.limit
	_layout.get_node("%Vsync").text = "垂直同步　" + ("开" if preferences.sync else "关")
