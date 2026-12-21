extends "res://menus/views/widgets.gd"
## 饮食与随身药囊共用静态 DiningPanel.tscn 容器面板。只呈现食物在游戏里可见的资料。

const Ornament = preload("res://ui/ornament.gd")
const DINING_SCENE := preload("res://ui/scenes/DiningPanel.tscn")


func frame(title: String, subtitle: String, stamp: String, hint: String) -> VBoxContainer:
	var view: Control = DINING_SCENE.instantiate()
	ui.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame_panel: PanelContainer = view.get_node("%FramePanel")
	frame_panel.add_theme_stylebox_override("panel", Ink.box(Color("10191fdc"), Ink.GOLD, 1, 16))
	Ornament.attach(frame_panel)

	var header_panel: PanelContainer = view.get_node("%HeaderPanel")
	header_panel.add_theme_stylebox_override("panel", Ink.box(Color("1c3c464f"), Color.TRANSPARENT, 0, 16))

	var seal_panel: PanelContainer = view.get_node("%SealPanel")
	seal_panel.add_theme_stylebox_override("panel", Ink.box(SEAL, Color("d38462"), 1, 2))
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

	var back_btn: Button = view.get_node("%BackButton")
	back_btn.name = "back"
	Ink.style_button(back_btn, false)
	back_btn.add_theme_font_size_override("font_size", 18)
	back_btn.pressed.connect(ui.guard(ui.back))

	var hint_lbl: Label = view.get_node("%HintLabel")
	hint_lbl.text = hint
	hint_lbl.add_theme_font_size_override("font_size", 17)
	hint_lbl.add_theme_color_override("font_color", Ink.MUTED)

	return view.get_node("%BodySlot") as VBoxContainer
