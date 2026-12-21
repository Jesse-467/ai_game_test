extends Control
## 只在图标与地图的实际命中范围内拦截输入。使用静态 HudOverlay.tscn 容器树布局。
const Regions = preload("res://core/region_catalog.gd")
const Seasons = preload("res://core/seasons.gd")
const Lineup = preload("res://menus/domain/lineup.gd")
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
const Ink = preload("res://ui/ink.gd")
const Chart = preload("res://ui/chart.gd")
const Library = preload("res://art/art_library.gd")
const IconButton = preload("res://ui/icon_button.gd")
const RoundMap = preload("res://ui/minimap_mask.gd")
const HUD_SCENE := preload("res://ui/scenes/HudOverlay.tscn")

signal action(key: String)

var _art: Library
var _world
var _view: Control
var _minimap_slot: Control
var _chart := Chart.new()
var _resources := {}
var _era: Label
var _region: Label
var _site: Label
var _quest: Label
var _task_title: Label
var _expand: IconButton
var _party: HBoxContainer
var _sound: IconButton
var _prompt: Label
var _last_near := ""
var _inside_court := false
var _camp: VBoxContainer
var _progress: Label
var _status: Label
var _embers: Array[Control] = []


func setup(art: Library, world) -> void:
	_art = art
	_world = world
	mouse_filter = MOUSE_FILTER_IGNORE
	_view = HUD_SCENE.instantiate()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_minimap_slot = _view.get_node("%MinimapSlot")
	_site = _style_label(_view.get_node("%SiteLabel"), 18, Color("ffdf98"), false)
	_region = _style_label(_view.get_node("%RegionLabel"), 29, Color("ffe6ab"), true)
	_era = _style_label(_view.get_node("%EraLabel"), 18, Ink.TEXT, false)

	_camp = _view.get_node("%CampStatus")
	_style_label(_view.get_node("%WindCaption"), 17, Ink.TEXT, false)
	_progress = _style_label(_view.get_node("%FireCaption"), 17, Color("ffe1a0"), false)
	_status = _style_label(_view.get_node("%FieldStatus"), 20, Color("ffde92"), false)
	for i in 3:
		_embers.append(_view.get_node("%%Fire%d" % (i + 1)))
	var exp_icon: TextureRect = _view.get_node("%ExpIcon")
	exp_icon.texture = _art.sheets.tile("sigils", 9)
	exp_icon.texture_filter = TextureRect.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var silver_icon: TextureRect = _view.get_node("%SilverIcon")
	silver_icon.texture = _art.sheets.tile("sigils", 10)
	silver_icon.texture_filter = TextureRect.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_resources["exp"] = _style_label(_view.get_node("%ExpValue"), 19, Color("ffe29a"), false)
	_resources["silver"] = _style_label(_view.get_node("%SilverValue"), 19, Color("ffe29a"), false)

	var toolbar: HBoxContainer = _view.get_node("%ToolBar")
	for button: IconButton in toolbar.get_children():
		_bind_button(button)
	_sound = toolbar.get_node("Hud_audio")

	_task_title = _style_label(_view.get_node("%TaskTitle"), 26, Color("ffdd8c"), true)
	_expand = _task_title.get_parent().get_node("Hud_quest")
	_bind_button(_expand)
	_quest = _style_label(_view.get_node("%QuestLabel"), 19, Color("fff7da"), false)
	_quest.add_theme_constant_override("line_spacing", 4)

	var mask := RoundMap.new()
	_minimap_slot.add_child(mask)
	mask.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mask.add_child(_chart)
	_chart.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_chart.chosen.connect(func(_at): action.emit("local_map"))
	_chart.tooltip_text = "查看附近舆图　Tab"
	# 将罗盘金框直接挂在 _minimap_slot 同级坐标系内，彻底杜绝缩放或边距造成的圆框与阴影错位。
	var ring := Control.new()
	ring.name = "MinimapRing"
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	_minimap_slot.add_child(ring)
	ring.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ring.draw.connect(_draw_minimap_ring.bind(ring))

	_style_label(_view.get_node("%ControlsHint"), 16, Ink.TEXT, false)
	_prompt = _style_label(_view.get_node("%InteractPrompt"), 21, Ink.TEXT, false)
	_prompt.hide()
	_party = _view.get_node("%PartyRow")
	for card in _party.get_children():
		_style_label(card.get_node("Identity/MemberName"), 17, Ink.TEXT, false)
		_style_label(card.get_node("Identity/Health"), 16, Ink.JADE, false)
	_world.labels.hud_parts.assign([_minimap_slot, _site, _region, _era, _camp, _status, exp_icon.get_parent().get_parent(),
		toolbar, _task_title, _expand, _quest, _prompt, _party, _view.get_node("%ControlsHint")])
	ring.queue_redraw()


func _draw_minimap_ring(ring: Control) -> void:
	var center := ring.size * 0.5
	var radius := minf(ring.size.x, ring.size.y) * 0.5 - 1.0
	ring.draw_arc(center, radius + 0.5, 0, TAU, 108, Color("211716da"), 5, true)
	ring.draw_arc(center, radius + 1.0, 0, TAU, 108, Color("ffe09b"), 2, true)
	for angle in range(0, 360, 90):
		var tip := center + Vector2.from_angle(deg_to_rad(angle)) * (radius + 1.0)
		ring.draw_circle(tip, 4.0, Color("28190d"))
		ring.draw_circle(tip, 2.5, Ink.GOLD)


func _style_label(node: Label, px: int, tint: Color, brush: bool) -> Label:
	if brush:
		node.add_theme_font_override("font", Ink.heading())
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", tint)
	node.add_theme_color_override("font_outline_color", Color("141619ef"))
	node.add_theme_color_override("font_shadow_color", Color("100d0bd8"))
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.add_theme_constant_override("outline_size", 4)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return node


func _bind_button(button: IconButton) -> void:
	button.glyph = _art.sheets.tile("sigils", button.seal_index)
	var action_key := String(button.name).trim_prefix("Hud_")
	button.pressed.connect(action.emit.bind(action_key))


func set_quest_open(expanded: bool) -> void:
	_expand.fold = -1 if expanded else 1
	_expand.tooltip_text = ("收起任务" if expanded else "展开任务") + "　T"
	_task_title.visible = expanded
	_quest.visible = expanded


func update_view(state: Dictionary, rules, quest: String) -> void:
	var region: Dictionary = rules.db.MAPS[state.currentMapId]
	_inside_court = region.has("parentMap")
	_view.get_node("%ToolBar").get_node("Hud_map").visible = not _inside_court
	_last_near = ""
	_prompt.hide()
	_era.text = Seasons.current_era(state)
	_refresh_wind(state.worldFlags)
	_region.text = Regions.display_region(region, state)
	_resources.exp.text = str(state.exp)
	_resources.silver.text = str(state.silver)
	_quest.text = "沿南门返回涿郡，再续行程" if _inside_court else quest
	_quest.add_theme_font_size_override("font_size", 17 if quest.length() > 54 else 19)
	_chart.configure(_world, false)
	var fighters := Lineup.fighters(state)
	for i in _party.get_child_count():
		var card := _party.get_child(i) as HBoxContainer
		card.visible = i < fighters.size()
		if card.visible:
			var member: Dictionary = fighters[i]
			card.get_node("Portrait").texture = _art.sprite(member)
			card.get_node("Identity/MemberName").text = member.name
			card.get_node("Identity/Health").text = "血 %s" % rules.stats(member).hp
	queue_redraw()


func _refresh_wind(flags: Dictionary) -> void:
	var was_active := _camp.visible
	_camp.visible = _world.watch.wind
	if not _camp.visible:
		return
	var lit := 0
	for flag in Changshe.FIRE_SITES.values():
		lit += int(flags.get(flag, false))
	_progress.text = "营中火势　%d / 3" % lit
	for i in _embers.size():
		_embers[i].kindle(i < lit, was_active)


func set_travel_status(text: String) -> void:
	_status.text = text
	_status.visible = not text.is_empty()


func set_location(place: String, hint: String) -> void:
	_site.text = place
	_chart.tooltip_text = (hint + "\n" if not hint.is_empty() else "") + "展开舆图　Tab"


func set_sound(muted: bool) -> void:
	_sound.glyph = _art.sheets.tile("sigils", 7 if muted else 6)
	_sound.tooltip_text = "开启声音" if muted else "关闭声音"


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not _world:
		return
	var near: Dictionary = _world.actions.nearest
	var key := "" if near.is_empty() else "%s/%s" % [near.id, near.get("badge", "")]
	if key == _last_near:
		return
	_last_near = key
	_prompt.visible = not key.is_empty()
	if _prompt.visible:
		var verb := "交谈" if near.has("resident") else "查看"
		if near.has("portal"):
			_prompt.text = "E　·　" + (near.name if near.leaving else "进入" + near.name)
			return
		match near.get("badge", ""):
			"商铺", "备药", "军需", "酒肆", "补给": verb = "买卖"
			"饮食", "敬酒": verb = "察看饮食"
			"机关", "追踪", "物证", "勘查", "搜箭", "寻人", "断旗", "拆芯": verb = "查探"
			"行脚": verb = "查看行脚图"
			"同行", "主线", "高人", "知己", "招募", "传闻", "军门", "囚车", "降营": verb = "交谈"
			"军情", "急信", "机巧", "法场", "宫变": verb = "查探"
			_:
				if not near.has("resident") and not near.get("badge", "").is_empty():
					verb = near.badge
		_prompt.text = "E　·　" + verb
