extends ColorRect
## 临时按键页在卷首、探索与交锋共用。关闭前只接收本页操作，不推进身后的场面。
const Ink = preload("res://ui/ink.gd")
const Bindings = preload("res://app/controls/bindings.gd")
const PAIR := preload("res://ui/scenes/ControlPair.tscn")
const TITLES := {
	"title": "卷首", "title_options": "卷首设置", "confirm": "重启行程",
	"walk": "走街访人", "options": "小憩片刻", "reader": "翻阅读本", "atlas": "随行舆图",
	"revealing": "听人说话", "dialogue": "交谈", "proof": "举证与比照", "reply": "作答",
	"chapter": "时节更替", "chapter_confirm": "行卷确认", "ride_scroll": "启程途中",
	"company": "同行留影", "ending": "终卷", "dining": "席间", "satchel": "药囊",
	"banquet": "同席叙话", "meal_confirm": "临席确认",
	"roster": "武学行囊", "shop": "市肆", "pages": "翻阅卷册", "review": "查看变更",
	"riding": "异地行脚", "prep": "临阵整队", "turn": "轮到我方", "target": "选择目标",
	"busy": "交锋中", "inspect": "人物札记", "log": "战报", "guide": "战斗说明",
	"prompt": "撤回确认", "result": "战果", "staging": "演出中"
}

signal returned(context: String, key: int)
var _context := ""
var _returning := false
var _actions: Array[Button] = []
var _action := 0


func _ready() -> void:
	%Panel.add_theme_stylebox_override("panel", Ink.box(Color("102029e8"), Ink.GOLD, 1, 22))
	%Headline.add_theme_font_override("font", Ink.heading())
	Ink.style_button(%Dismiss, true)
	Ink.style_button(%Redo, false)
	Ink.style_button(%Retreat, false)
	%Dismiss.pressed.connect(_close)
	%Retreat.pressed.connect(_close.bind(KEY_ESCAPE | KEY_MASK_SHIFT))
	%Redo.pressed.connect(_close.bind(KEY_Y))
	set_process_input(false)


func present(context: String, crest: Texture2D) -> void:
	if visible or get_tree().paused:
		return
	_context = context
	_returning = false
	%Stamp.texture = crest
	%Headline.text = "按键一览　·　" + TITLES.get(context, "行旅")
	Ink.clear(%Bindings)
	for entry in Bindings.rows(context):
		var pair: HBoxContainer = PAIR.instantiate()
		pair.get_node("Action").text = entry[2]
		pair.get_node("Key").text = Bindings.key_name(entry[1])
		pair.get_node("Pad").text = Bindings.pad_name(entry[0])
		%Bindings.add_child(pair)
	%Detail.text = _detail(context)
	%Retreat.visible = context in ["prep", "turn", "target", "busy"]
	%Redo.visible = context == "prep"
	%Notes.text = "上表为合页后的操作。左右选择下方动作，回车或 A 确认。" if %Retreat.visible else "合页后可使用上表中的操作。"
	_actions.clear()
	for button: Button in [%Redo, %Retreat, %Dismiss]:
		if button.visible:
			_actions.append(button)
	_highlight(_actions.size() - 1)
	show()
	set_process_input(true)
	get_tree().paused = true


func _highlight(index: int) -> void:
	_action = posmod(index, _actions.size())
	for i in _actions.size():
		Ink.style_button(_actions[i], i == _action)


func _detail(context: String) -> String:
	match context:
		"walk":
			return "WASD、方向键、十字键或左摇杆行走，滚轮或右摇杆上下调整远近。按住 LT 或 RT 再按组合键。R3 是按下右摇杆。"
		"prep":
			return "用方向键、十字键或左摇杆选位。选中一人后再选位置，可与其他同伴互换。开战前可以反复试阵。"
		"turn", "target":
			return "方向键或左摇杆选择目标。再按同一招可收招。按下左杆 L3 切倍速，按下右杆 R3 立即调息，用去这次行动。"
		"staging":
			return "合页后继续观看。等人物站定、说完当前一句，再选下一步。"
		"proof":
			return "用方向键或左摇杆挑选证物。留作比照不会出示。取消时先撤掉选中，再收起比照。"
		"dialogue", "revealing":
			return "等人物站定、这一句展完后可回顾已读的言语。翻看时不会替你作答。"
		"satchel":
			return "上下选人，左右选物。确认前可核对用药效果与余量。"
		"meal_confirm":
			return "再确认一次才会用去。若想先想一想，可原地撤销。"
		"chapter_confirm", "confirm":
			return "默认保留眼下的行程。左右选定后，再按一次确认。"
		"options", "title_options":
			return "方向键或左摇杆选择。可切换的选项支持右键或 Shift + Enter 倒着选一档。"
		"riding":
			return "驿马只在据点之间赶路。到达后请亲自走访。"
		"log":
			return "左右切换回合，可循环到全卷。Tab 在本回与全卷之间切换，上下翻读。"
		"inspect":
			return "左右切换人物札记的页签，上下翻读。LB、RB 可以翻到另一名人物。"
		"prompt":
			return "左右选择，确认前默认继续交锋。"
		"result":
			return "上下翻阅战果，确认后返回旅途。"
	return "使用方向键、十字键或左摇杆选择。按 F1 或手柄 View 可以随时合上此页。"


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not get_window().has_focus():
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			_close()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and event.shift_pressed and %Retreat.visible:
			_close(KEY_ESCAPE | KEY_MASK_SHIFT)
		elif event.keycode in [KEY_ESCAPE, KEY_F1]:
			_close()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_actions[_action].pressed.emit()
		elif event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_TAB]:
			_highlight(_action + (-1 if event.keycode == KEY_LEFT or event.shift_pressed else 1))
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: _highlight(_action - 1)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: _highlight(_action + 1)
			JOY_BUTTON_A: _actions[_action].pressed.emit()
			JOY_BUTTON_B, JOY_BUTTON_BACK: _close()


func _close(action: int = KEY_NONE) -> void:
	if not visible or _returning:
		return
	_returning = true
	_finish.call_deferred(action)


func _finish(action: int) -> void:
	hide()
	set_process_input(false)
	get_tree().paused = false
	returned.emit(_context, action)
