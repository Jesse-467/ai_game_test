@tool
extends Node2D
## 编辑器只绘制正北朝上的施工平面。每格、占地和事件点直接对应 40px 逻辑格。
## F6 和主线使用相同的 WorldStage3D，编辑器不建战役、不读玩家存档。
const Recording = preload("res://app/recording.gd")
const Regions = preload("res://core/region_catalog.gd")
const Grid = preload("res://world/grid.gd")
const Library = preload("res://art/art_library.gd")
const Planner = preload("res://world/regions/planner.gd")
const District = preload("res://world/district.gd")
const Objects = preload("res://world/view/objects.gd")
const FreeRoam = preload("res://world/free_roam.gd")
const Chest = preload("res://world/props/treasure_chest.gd")

@export var region_id := "zhuojun_inn":
	set(value):
		region_id = value
		_schedule()
@export_group("编辑器预览")
@export_enum("T0", "T1", "T2", "T3", "T4", "T5", "T6", "T7") var season := "T0":
	set(value):
		season = value
		_schedule()
## 只改变单独打开地区时的漫游起点。主线的出生、传送与读档均不读取这一项。
@export var preview_landmark := "":
	set(value):
		preview_landmark = value
		queue_redraw()
@export var show_collisions := false:
	set(value):
		show_collisions = value
		queue_redraw()
@export var show_events := true:
	set(value):
		show_events = value
		queue_redraw()
@export var show_site_names := true:
	set(value):
		show_site_names = value
		queue_redraw()
@export_tool_button("重读地图布局") var rebuild := _build_editor

const INKS := [
	Color("58714e"), Color("c3d8ea"), Color("83583b"), Color("aa8055"), Color("777e80"),
	Color("2e677a"), Color("975f39"), Color("758046"), Color("bd9949")
]

var _art: Library
var _district: District
var _points: Array = []
var _font: Font
var _queued := false


func _validate_property(property: Dictionary) -> void:
	if not Engine.is_editor_hint():
		return
	if property.name == "preview_landmark" and _district:
		var choices := PackedStringArray([""])
		for mark in _district.marks:
			choices.append(mark.name)
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(choices)
	elif property.name == "region_id":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(Regions.Store.read(Regions.SOURCE).get("MAPS", {}).keys())


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint():
		_schedule()
	elif get_tree().current_scene == self:
		position = Vector2.ZERO
		_build_editor()


func build(location: Dictionary, when: String, art: Library) -> District:
	_art = art
	for child in get_children():
		if child is Chest:
			for point in location.npcs:
				if point.id == child.item_id:
					child.place_record(point)
	_district = Planner.build(location, when)
	for child in get_children():
		if child is Chest:
			_district.install_lockbox(child.item_id, child.position)
	if Engine.is_editor_hint():
		queue_redraw()
	return _district


func sync_inventory(opened: Dictionary, navigation) -> void:
	for child in get_children():
		if child is Chest:
			child.sync(opened)
			var tile: Vector2i = child.cell()
			_district.movable(Rect2i(tile, Vector2i.ONE), not child.opened)
			navigation.set_obstacle(tile, _district.blocked[Grid.index(tile)] != 0)


func _schedule() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree() or _queued:
		return
	_queued = true
	_build_editor.call_deferred()


func _build_editor() -> void:
	_queued = false
	if not is_inside_tree():
		return
	_art = Library.new()
	_font = load("res://art/fonts/Wenkai.ttf")
	var regions := Regions.load_maps()
	if not regions.has(region_id):
		return
	var location: Dictionary = regions[region_id]
	_points = location.npcs
	var requested := season if Engine.is_editor_hint() else Recording.setting("season", season)
	var when := Regions.season_for(location, requested)
	build(location, when, _art)
	if Engine.is_editor_hint():
		notify_property_list_changed()
	elif get_tree().current_scene == self:
		var roam := FreeRoam.new()
		add_child(roam)
		roam.open(_district, location, when, _art, Recording.setting("landmark", preview_landmark))


func _draw() -> void:
	if not Engine.is_editor_hint() or not _district:
		return
	for y in Grid.SIZE.y:
		for x in Grid.SIZE.x:
			var tile := Vector2i(x, y)
			var box := Grid.bounds(Rect2i(tile, Vector2i.ONE))
			draw_rect(box, INKS[_district.surface(tile)])
			if show_collisions and _district.blocked[Grid.index(tile)]:
				draw_rect(box.grow(-1), Color("f727487c"))
	for item in _district.objects:
		if item.footprint.has_area():
			var bounds := Grid.bounds(item.footprint)
			draw_rect(bounds, Color("29180859"))
			draw_rect(bounds, Color("e9c392bc"), false, 2)
		if item.door != Vector2.ZERO:
			draw_circle(item.door, 7.0, Color("59efbc"))
	if show_site_names and _font:
		for mark in _district.marks:
			var point := Grid.middle(mark.cell)
			if mark.name == preview_landmark:
				draw_arc(point, Grid.TILE * 0.78, 0.0, TAU, 32, Color("57ffe0"), 4.0)
			var start := point - Vector2(106, 32)
			draw_string_outline(_font, start, mark.name, HORIZONTAL_ALIGNMENT_CENTER, 212, 21, 4, Color("172437"))
			draw_string(_font, start, mark.name, HORIZONTAL_ALIGNMENT_CENTER, 212, 21, Color("ffdc86"))
	if show_events:
		for p in _points:
			if region_id == "zhuojun_inn" and p.id.begins_with("t1_") != (season == "T1"):
				if p.id.begins_with("t1_") or p.id.begins_with("t0_") or p.id in ["su_qingyi", "shi_a", "ambush_scout", "xuanfu_boss"]:
					continue
			if region_id == "luoyang" and p.id.begins_with("t5_") != (season == "T5") and p.id != "t4_supplier":
				continue
			if p.get("node_item", false):
				continue
			var marker := Objects.illustration(p, _art)
			var at := Grid.at(p.x, p.y)
			var h := Objects.height(p) * Grid.TILE
			if p.id in Objects.TRACE_SIZE:
				h = Objects.TRACE_SIZE[p.id].y * Grid.TILE
			if marker.texture:
				draw_texture_rect(marker.texture, Rect2(at - Vector2(h * 0.5, h), Vector2(h, h)), false)
			draw_circle(at, 4.0, Color("ffe292"))
