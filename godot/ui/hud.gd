extends Control
## 只在图标与地图的实际命中范围内拦截输入。使用静态 HudOverlay.tscn 容器树布局。
const Regions = preload("res://core/region_catalog.gd")
const Seasons = preload("res://core/seasons.gd")
const Lineup = preload("res://menus/domain/lineup.gd")
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
const Ink = preload("res://ui/ink.gd")
const Chart = preload("res://ui/chart.gd")
const Speech = preload("res://ui/speech.gd")
const Library = preload("res://art/art_library.gd")
const IconButton = preload("res://ui/icon_button.gd")
const Prompt = preload("res://ui/hud_prompt.gd")
const QuestCopy = preload("res://ui/quest_copy.gd")
const HUD_SCENE := preload("res://ui/scenes/HudOverlay.tscn")
const SHORTCUTS := {
	"map": ["行脚图", "M", "RT + LB"],
	"cultivation": ["武学行囊", "C", "X"],
	"chronicle": ["山河志", "J", "Y"],
	"casebook": ["证物袋", "B", "RT + Y"],
	"history": ["对话回顾", "Y", "LT + Y"],
	"arena": ["燕赵演武", "P", "RT + X"],
	"save": ["记下行程", "F5", "LT + RB"],
}
const PAD_HELP := "A  交互　·　RB  换目标　·　LB  查附近　·　X  武学　·　Y  山河志　·　View  按键"

signal action(key: String)

var _art: Library
var _world
var _view: Control
var _minimap_slot: Control
var _chart: Chart
var _toolbar: HBoxContainer
var _controls_hint: Label
var _keyboard_help := ""
var _gamepad := false
var _place := ""
var _place_note := ""
var _resources := {}
var _era: Label
var _region: Label
var _site: Label
var _quest: Label
var _quest_note: Label
var _instruction := ""
var _quest_open := true
var _task_title: Label
var _expand: IconButton
var _party: HBoxContainer
var _sound: IconButton
var _prompt: Prompt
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

	_toolbar = _view.get_node("%ToolBar")
	for button: IconButton in _toolbar.get_children():
		_bind_button(button)
	_sound = _toolbar.get_node("Hud_audio")

	_task_title = _style_label(_view.get_node("%TaskTitle"), 26, Color("ffdd8c"), true)
	_expand = _task_title.get_parent().get_node("Hud_quest")
	_bind_button(_expand)
	_quest = _style_label(_view.get_node("%QuestLabel"), 20, Color("fff7da"), false)
	_quest.add_theme_constant_override("line_spacing", 4)
	_quest_note = _style_label(_view.get_node("%QuestNote"), 18, Color("bfece2"), false)
	_quest_note.add_theme_constant_override("line_spacing", 3)

	_chart = _view.get_node("%PocketChart")
	_chart.chosen.connect(func(_at): action.emit("local_map"))
	var ring: Control = _view.get_node("%MinimapRing")
	ring.draw.connect(_draw_minimap_ring.bind(ring))
	ring.resized.connect(ring.queue_redraw)

	_controls_hint = _style_label(_view.get_node("%ControlsHint"), 16, Ink.TEXT, false)
	_keyboard_help = _controls_hint.text
	_prompt = _view.get_node("%Nearby")
	_style_label(_view.get_node("%InteractPrompt"), 22, Color("ffe2a0"), false)
	_style_label(_view.get_node("%NearbyName"), 21, Ink.TEXT, false)
	_style_label(_view.get_node("%CycleHint"), 18, Color("a8ffdb"), false)
	_party = _view.get_node("%PartyRow")
	for card in _party.get_children():
		_style_label(card.get_node("Identity/MemberName"), 17, Ink.TEXT, false)
		_style_label(card.get_node("Identity/Health"), 16, Ink.JADE, false)
	_world.labels.hud_parts.assign([_minimap_slot, _site, _region, _era, _camp, _status, _view.get_node("%ResourcesRow"),
		_toolbar, _task_title, _expand, _quest, _quest_note, _prompt, _party, _controls_hint])
	set_gamepad(_gamepad)
	ring.queue_redraw()


func _draw_minimap_ring(ring: Control) -> void:
	var center := ring.size * 0.5
	var radius := minf(ring.size.x, ring.size.y) * 0.5 - 1.0
	ring.draw_arc(center, radius + 0.5, 0, TAU, 108, Color("211716da"), 5, true)
	ring.draw_arc(center, radius + 1.0, 0, TAU, 108, Color("ffe09b"), 2, true)
	for angle in [0, 90, 180]:
		var tip := center + Vector2.from_angle(deg_to_rad(angle)) * (radius + 1.0)
		ring.draw_circle(tip, 4.0, Color("28190d"))
		ring.draw_circle(tip, 2.5, Ink.GOLD)
	var north := center + Vector2.UP * (radius - 10.0)
	Speech.letter(ring, get_theme_default_font(), "北", Rect2(north - Vector2(10, 10), Vector2(20, 20)), 15, Ink.GOLD)


func _style_label(node: Label, px: int, tint: Color, brush: bool) -> Label:
	if brush:
		node.add_theme_font_override("font", Ink.heading())
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", tint)
	node.add_theme_color_override("font_outline_color", Color("10151af7"))
	node.add_theme_color_override("font_shadow_color", Color("100d0be4"))
	node.add_theme_constant_override("shadow_offset_x", 1)
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.add_theme_constant_override("outline_size", 5 if px >= 20 else 4)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return node


func _bind_button(button: IconButton) -> void:
	button.glyph = _art.sheets.tile("sigils", button.seal_index)
	var action_key := String(button.name).trim_prefix("Hud_")
	button.pressed.connect(action.emit.bind(action_key))


func set_quest_open(expanded: bool) -> void:
	_quest_open = expanded
	if expanded:
		_expand.unread = false
	_expand.fold = -1 if expanded else 1
	_show_quest()


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if not _controls_hint:
		return
	_controls_hint.text = PAD_HELP if _gamepad else _keyboard_help
	for key in SHORTCUTS:
		var button: IconButton = _toolbar.get_node("Hud_" + key)
		var shortcut: Array = SHORTCUTS[key]
		button.tooltip_text = shortcut[0] + "　" + shortcut[2 if _gamepad else 1]
	_show_quest()
	_show_location()


## 第一行交代当下所为，余行保留剧情给出的去处和另一种选择。
func _set_quest(text: String) -> void:
	if text != _instruction:
		if not _quest_open and not _instruction.is_empty() and not text.is_empty():
			_expand.unread = true
		_instruction = text
	_show_quest()


func _show_quest() -> void:
	var text := QuestCopy.for_display(_instruction, _gamepad)
	_quest.text = text.get_slice("\n", 0)
	_quest_note.text = text.substr(_quest.text.length()).strip_edges()
	var caption := "收起任务" if _quest_open else "展开任务"
	if _expand.unread:
		caption = "任务有变，展开查看"
	_expand.tooltip_text = caption + ("　LT + X" if _gamepad else "　T")
	_task_title.visible = _quest_open and not _status.visible and not _instruction.is_empty()
	_quest.visible = _quest_open and not _quest.text.is_empty()
	_quest_note.visible = _quest_open and not _quest_note.text.is_empty()


func update_view(state: Dictionary, rules, quest: String) -> void:
	var region: Dictionary = rules.db.MAPS[state.currentMapId]
	_toolbar.get_node("Hud_map").visible = not region.has("parentMap")
	_prompt.clear()
	_era.text = Seasons.current_era(state)
	_refresh_wind(state.worldFlags)
	_region.text = Regions.display_region(region, state)
	_show_location()
	_resources.exp.text = "修为 %d" % state.exp
	_resources.silver.text = "%d 文" % state.silver
	_set_quest(quest.strip_edges())
	_chart.configure(_world, false)
	var fighters := Lineup.fighters(state)
	for i in _party.get_child_count():
		var card := _party.get_child(i) as HBoxContainer
		card.visible = i < fighters.size()
		if card.visible:
			var member: Dictionary = fighters[i]
			card.get_node("Portrait").texture = _art.sprite(member)
			card.get_node("Identity/MemberName").text = member.name
			card.get_node("Identity/Health").text = "气血 %d" % rules.stats(member).hp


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
	# 计时与护送提示借用标题行，合起任务时仍可看见，不打断走动。
	_status.text = text
	_status.visible = not text.is_empty()
	_show_quest()


func set_location(place: String, hint: String) -> void:
	_place = place
	_place_note = hint
	_show_location()


func _show_location() -> void:
	_site.text = _place
	_site.visible = not _place.is_empty() and _place != _region.text
	var prefix := _place_note + "\n" if not _place_note.is_empty() else ""
	_chart.tooltip_text = prefix + ("展开舆图　LB" if _gamepad else "展开舆图　Tab")


func set_sound(muted: bool) -> void:
	_sound.glyph = _art.sheets.tile("sigils", 7 if muted else 6)
	_sound.tooltip_text = "开启声音" if muted else "关闭声音"


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not _world:
		return
	_prompt.refresh(_world.actions, _gamepad)
