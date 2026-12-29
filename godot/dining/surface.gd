extends "res://menus/views/widgets.gd"
## 饮食与随身药囊共用静态 DiningPanel.tscn 容器面板。只呈现食物在游戏里可见的资料。

const DINING_SCENE := preload("res://ui/scenes/DiningPanel.tscn")

var _exit_button: Button
var _key_hint: Label


func frame(title: String, subtitle: String, stamp: String) -> VBoxContainer:
	var view: Control = DINING_SCENE.instantiate()
	ui.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame_panel: PanelContainer = view.get_node("%FramePanel")
	frame_panel.add_theme_stylebox_override("panel", Ink.box(Color("0c1b23db"), Ink.GOLD, 1, 18))

	var header_panel: PanelContainer = view.get_node("%HeaderPanel")
	header_panel.add_theme_stylebox_override("panel", Ink.box(Color("1c3c464f"), Color.TRANSPARENT, 0, 16))

	var seal_panel: PanelContainer = view.get_node("%SealPanel")
	seal_panel.add_theme_stylebox_override("panel", Ink.box(Color(SEAL, 0.46), Color("d38462"), 1, 22))
	var seal_lbl: Label = view.get_node("%SealLabel")
	seal_lbl.text = stamp
	seal_lbl.add_theme_font_override("font", Ink.heading())
	seal_lbl.add_theme_font_size_override("font_size", 25)
	seal_lbl.add_theme_color_override("font_color", Ink.TEXT)

	var title_lbl: Label = view.get_node("%TitleLabel")
	title_lbl.text = title
	title_lbl.add_theme_font_override("font", Ink.heading())
	title_lbl.add_theme_font_size_override("font_size", 33)
	title_lbl.add_theme_color_override("font_color", Ink.GOLD)

	var sub_lbl: Label = view.get_node("%SubtitleLabel")
	sub_lbl.text = subtitle
	sub_lbl.add_theme_font_size_override("font_size", 18)
	sub_lbl.add_theme_color_override("font_color", Ink.MUTED)

	_exit_button = view.get_node("%BackButton")
	Ink.style_button(_exit_button, false)
	_exit_button.add_theme_font_size_override("font_size", 18)
	_exit_button.pressed.connect(ui.guard(ui.back))

	_key_hint = view.get_node("%HintLabel")
	_key_hint.add_theme_font_size_override("font_size", 17)
	_key_hint.add_theme_color_override("font_color", Ink.MUTED)

	return view.get_node("%BodySlot") as VBoxContainer


func controls(back: String, keys: String, pad: String) -> void:
	var label := "撤销" if ui.confirming else back
	_exit_button.text = "%s   %s" % [label, "B" if ui.gamepad else "Esc"]
	_key_hint.text = pad if ui.gamepad else keys


## 玉色标当前手选，最后一步的风险确认才转朱色。边线宽度提供额外形状线索。
static func indicate(button_node: Button, active: bool, caution := false) -> void:
	Ink.style_button(button_node, active)
	if not active:
		return
	for state_name in ["normal", "hover", "pressed"]:
		var fill := button_node.get_theme_stylebox(state_name) as StyleBoxFlat
		fill.border_width_left = 4
		fill.border_color = Ink.GOLD
		if not caution:
			fill.bg_color = Color("265c55ad") if state_name == "normal" else Color("327770bf")
