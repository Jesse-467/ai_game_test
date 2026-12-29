extends "res://menus/views/widgets.gd"
## 按钮和标签在本页构造时仅绑定一次。正文、侧栏及资源由同一静态画卷自动布局。

const OVERLAY = preload("res://menus/scenes/MenusOverlay.tscn")
const Ornament = preload("res://ui/ornament.gd")
const Regions = preload("res://core/region_catalog.gd")
const Seasons = preload("res://core/seasons.gd")


func frame(title: String, seal: String, subtitle: String, wallet := false) -> void:
	var page: Control = OVERLAY.instantiate()
	ui.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bind_sheet(page)
	_skin()
	write(sheet, "SealText", seal).add_theme_font_override("font", Ink.heading())
	write(sheet, "Title", title, Ink.GOLD).add_theme_font_override("font", Ink.heading())
	write(sheet, "Subtitle", subtitle, Ink.MUTED)
	var back: Button = page.get_node("%Close")
	action_button(back, ui.dismiss)
	var resources: HBoxContainer = page.get_node("%Resources")
	if wallet:
		_resource(resources, "修为", "exp", state.exp, Ink.JADE)
		_resource(resources, "银钱", "silver", state.silver, Ink.GOLD)
	else:
		text_line(resources, Seasons.current_era(state), 19, Ink.GOLD, RIGHT)
	ui.scroller = page.get_node("%Scroll")
	page.get_node("%Tabs").hide()
	foot("")


func set_gamepad(enabled: bool) -> void:
	var back: Button = sheet.get_node("%Close")
	back.text = ("回铺  " if ui.returning_to_shop else "合卷  ") + ("B" if enabled else "Esc")


func _skin() -> void:
	var cover: PanelContainer = sheet.get_node("%Cover")
	cover.add_theme_stylebox_override("panel", Ink.box(Color("0a1d27da"), Color.TRANSPARENT, 0, 18))
	Ornament.attach(cover)
	var token: PanelContainer = sheet.get_node("%Seal")
	token.add_theme_stylebox_override("panel", Ink.box(SEAL, Ink.GOLD, 1, 7))
	var stamp: Label = sheet.get_node("%SealText")
	stamp.add_theme_font_size_override("font_size", 26)
	var aside: PanelContainer = sheet.get_node("%Aside")
	aside.add_theme_stylebox_override("panel", Ink.box(Color("1b3a436e"), Color(Ink.GOLD, 0.32), 1, 14))


func _resource(parent: Control, caption: String, id: String, amount: int, tint: Color) -> void:
	var bar := row(parent, 7)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	var coin := Ink.art(host.icon_for(id))
	coin.custom_minimum_size = Vector2(28, 28)
	bar.add_child(coin)
	text_line(bar, caption, 17, Ink.MUTED)
	text_line(bar, str(amount), 21, tint, RIGHT)


func tabs(options: Dictionary, selected: String) -> void:
	var strip: TabBar = sheet.get_node("%Tabs")
	strip.clear_tabs()
	strip.tab_alignment = TabBar.ALIGNMENT_LEFT
	var height := strip.get_theme_font("font").get_height(strip.get_theme_font_size("font_size"))
	var gutter := maxf(9.0, ceilf((44.0 - height) * 0.5))
	strip.add_theme_color_override("font_selected_color", Ink.GOLD)
	strip.add_theme_color_override("font_hovered_color", Ink.TEXT)
	strip.add_theme_color_override("font_unselected_color", Ink.MUTED)
	for key in ["tab_selected", "tab_unselected", "tab_hovered", "tab_disabled", "tab_focus"]:
		var chosen: bool = key == "tab_selected"
		var fill := Color("2d5556a8") if chosen else Color("0c232d61")
		if key == "tab_hovered":
			fill = Color("335959b2")
		var style := Ink.box(fill, Ink.GOLD if chosen else Color.TRANSPARENT, 0, 9, 9)
		style.content_margin_left = 22
		style.content_margin_right = 22
		style.content_margin_top = gutter
		style.content_margin_bottom = gutter
		style.border_width_bottom = 2 if chosen else 0
		strip.add_theme_stylebox_override(key, style)
	for id in options:
		strip.add_tab(options[id])
		strip.set_tab_metadata(strip.tab_count - 1, id)
		if id == "map" and not ui.atlas.can_unroll(state):
			strip.set_tab_disabled(strip.tab_count - 1, true)
			var hint := "离开院落后，可在街上展开行脚图。" if ui.atlas.is_interior(state.currentMapId) else "眼前的事尚未了结。"
			strip.set_tab_tooltip(strip.tab_count - 1, hint)
	strip.current_tab = options.keys().find(selected)
	strip.tab_changed.connect(_changed.bind(strip))
	strip.show()


func _changed(index: int, bar: TabBar) -> void:
	if not bar.is_inside_tree() or index < 0 or index >= bar.tab_count:
		return
	var id: String = bar.get_tab_metadata(index)
	if id in ["cultivation", "map", "chronicle"]:
		ui.open(id)
	else:
		ui.switch_tab(id)


func seal_page() -> void:
	# 隐藏本页未用的容器，留给长正文的空间不受空行间距影响。
	sheet.get_node("%Aside").visible = side.get_child_count() > 0
	tools.visible = tools.get_child_count() > 0
	tray.visible = tray.get_child_count() > 0
	sheet.get_node("%Scroll").visible = list.get_child_count() > 0
