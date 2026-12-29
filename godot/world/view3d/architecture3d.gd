@tool
extends Node3D
## Builds modular Han-dynasty 3D architecture, enterable Zhuojun Inn with roof cutaway,
## military camp tents/watchtowers/palisades, spinning 3D waterwheel, fences,
## and grounded HD-2D trees/props directly from District blueprints.

const Waterwheel = preload("res://world/view3d/waterwheel.gd")
const SignalFire = preload("res://world/view3d/camp_signals.gd")
const Service = preload("res://world/view3d/interiors/refreshments.gd")
const Lockbox = preload("res://world/view3d/interiors/lockbox.gd")
const Archive = preload("res://world/view3d/interiors/archive.gd")
const Inlay = preload("res://world/view3d/interiors/inlay.gd")
const JoineryHall = preload("res://world/view3d/interiors/hall.gd")
const Domestic = preload("res://world/view3d/domestic.gd")
const MedicineCart = preload("res://world/view3d/medicine_cart.gd")
const ShadowWindow = preload("res://world/view3d/shadow_window.gd")
const Detail = preload("res://world/view3d/site_furnishings.gd")
const Field = preload("res://world/view3d/field_events.gd")
const Roof = preload("res://world/view3d/roof_frame.gd")
const Banner = preload("res://world/view3d/shaders/banner.gdshader")
const Woodcraft = preload("res://world/view3d/woodcraft.gd")
const Inn = preload("res://world/regions/inn_plan.gd")
const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Library = preload("res://art/art_library.gd")
const Space3D = preload("res://world/view3d/space3d.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")

## 仅登记室内和门洞。淡出由视线层统一处理，单一材质不会同时受到两种遮挡动画驱动。
var cutaways: Dictionary[Node3D, Array] = {}
var doorframes: Dictionary[String, MeshInstance3D] = {}
var _field: Field
var _district: District
var _interiors: Array[Domestic] = []
var _archives: Array[Archive] = []
var _tables: Array[Service] = []
var _lockboxes: Array[Lockbox] = []
var _signals: Array[SignalFire] = []
var _wagon: MedicineCart
var _window: ShadowWindow
var _waterwheel: Waterwheel
var _flag_count := 0
var _craft: Woodcraft
var _mats: Materials
var _art: Library


func build(district: District, mats: Materials, art: Library) -> void:
	_district = district
	_mats = mats
	_art = art
	cutaways.clear()
	doorframes.clear()
	_interiors.clear()
	_archives.clear()
	_lockboxes.clear()
	_tables.clear()
	_signals.clear()
	_flag_count = 0
	_craft = Woodcraft.new(mats)
	_waterwheel = null
	_window = null
	_wagon = null
	for child in get_children():
		child.queue_free()

	_field = Field.new()
	add_child(_field)
	_field.build(district, mats)
	for id: String in district.lockboxes:
		var point: Vector2 = district.lockboxes[id]
		var chest := Lockbox.new()
		chest.position = Space3D.to_3d(point, Space3D.ground_y(district, point))
		add_child(chest)
		chest.build(id, mats)
		_lockboxes.append(chest)
	for feature in district.landmarks:
		_furnish(feature)
	if district.id == "zhuojun_inn":
		_build_zhuojun_inn(district.winter)
	for hall in district.halls:
		_build_hall(hall, district.winter)
	for gallery: Rect2 in district.galleries:
		_build_gallery(gallery, district.winter)

	for item: District.Prop in district.objects:
		if item.canopy:
			continue
		if district.id == "zhuojun_inn" and item.sheet == "han_interior":
			_build_inn_furniture(item)
			continue
		_build_prop(item, district)


func _furnish(feature: Dictionary) -> void:
	if feature.kind.begins_with("rig_") or feature.kind in ["beacon_pier", "river_dip"]:
		return
	var anchor := Grid.bounds(feature.area).get_center()
	var base := Space3D.to_3d(anchor, Space3D.ground_y(_district, anchor))
	match feature.kind:
		"service", "tea_service":
			var service := Service.new()
			service.position = base
			add_child(service)
			service.build(feature, _mats)
			_tables.append(service)
		"granary_signal", "kiln_draft":
			var event := SignalFire.new()
			event.position = base
			add_child(event)
			event.build(feature, _mats)
			_signals.append(event)
		"chess_table", "study_window", "library_recess":
			var archive := Archive.new()
			archive.position = base
			add_child(archive)
			archive.build(feature, _mats)
			_archives.append(archive)
		"stone_classics", "sleeping_mat", "rope_basket", "book_dryer", "herb_cabinet", "night_stand":
			var furniture := Domestic.new()
			furniture.position = base
			add_child(furniture)
			furniture.build(feature, _mats)
			_interiors.append(furniture)
		"cart":
			var wagon := MedicineCart.new()
			wagon.position = base
			add_child(wagon)
			wagon.park(_mats, Vector2(feature.area.size), "grain")
		"barrow", "herb_wagon":
			var barrow: bool = feature.kind == "barrow"
			var wheel := MedicineCart.new()
			wheel.position = base + Vector3.FORWARD * (0.19 if barrow else 0.0)
			wheel.set_meta(&"site", feature.site)
			add_child(wheel)
			wheel.build(_mats, barrow)
			if not barrow:
				_wagon = wheel
		"feast":
			var table := _craft.feast(self, base, Vector2(feature.area.size))
			if not feature.site.is_empty():
				table.set_meta(&"site", feature.site)
		"silhouette":
			_window = ShadowWindow.new()
			_window.position = base + Vector3.BACK * (feature.area.size.y * 0.5 + 0.19)
			_window.set_meta(&"site", feature.site)
			add_child(_window)
			_window.furnish(_mats, _art, feature.area.size.x)
		"table":
			_craft.inn_table(self, base, feature.variant)
		"counter":
			_craft.counter(self, base, feature.area.size.x * 0.98)
		"brazier":
			_craft.brazier(self, base)
		"lamp":
			_craft.pillar(self, base, 1.82, 0.072)
			_box(self, Vector3(0.52, 0.085, 0.12), base + Vector3(0.18, 1.76, 0), _mats.material("wood_dark"))
			_craft.lamp(self, base + Vector3(0.31, 1.72, 0), 0.75)
		"court_light":
			_gate_light(base + Vector3.BACK * (feature.area.size.y * 0.5))
		"pavilion":
			var root := Node3D.new()
			add_child(root)
			root.position = base
			for sx: float in [-1, 1]:
				for sz: float in [-1, 1]:
					_craft.pillar(root, Vector3(sx * 1.2, 0, sz * 0.72), 2.2, 0.1)
			_pitched_roof(root, Vector3.UP * 2.2, 3.8, 2.8, 1.20, _district.winter)
			_craft.inn_table(root, Vector3.ZERO, 1)
		_:
			var model := Detail.new()
			model.position = base
			if not feature.get("site", "").is_empty():
				model.set_meta(&"site", feature.site)
			add_child(model)
			model.furnish(feature, _mats)


## 附院南门的朱漆抱柱和灯钩贴着南立面，不占门内通道。支座接地，随灯一同避让视线。
func _gate_light(face: Vector3) -> void:
	var post := Node3D.new()
	post.position = face
	add_child(post)
	var wood := _mats.material("wood_dark")
	var trim := _mats.material("bronze")
	_box(post, Vector3(0.39, 0.28, 0.35), Vector3(0, 0.14, 0.15), _mats.material("stone_coping"))
	_box(post, Vector3(0.243, 2.03, 0.192), Vector3(0, 1.237, 0.086), _mats.material("carved_red"))
	for y: float in [0.316, 1.97]:
		_box(post, Vector3(0.272, 0.046, 0.222), Vector3(0, y, 0.095), trim)
	_box(post, Vector3(0.477, 0.113, 0.332), Vector3(0, 2.063, 0.139), wood)
	_box(post, Vector3(0.571, 0.107, 0.714), Vector3(0, 2.17, 0.326), _mats.material("cloud_lintel"))
	_craft.lamp(post, Vector3(0, 2.119, 0.471), 1.07)


func refresh(state: Dictionary, points: Array[Dictionary]) -> void:
	_field.refresh(state.worldFlags)
	for table in _tables:
		var active := table.site.is_empty() or points.any(func(p: Dictionary) -> bool: return p.id == table.site)
		table.sync(active, state.worldFlags)
	for chest in _lockboxes:
		chest.visible = not state.openedChests.get(chest.site, false)
	for event in _signals:
		event.sync(state.worldFlags)
	for archive in _archives:
		archive.sync(state.worldFlags)
	for furniture in _interiors:
		furniture.sync(state.worldFlags)
	if _wagon:
		_wagon.visible = not state.worldFlags.get("FLAG_T2_MEDICINE_LOADED", false) \
			and not state.worldFlags.get("FLAG_T2_MEDICINE_RETURN", false)


func tick(delta: float, time: float, hero_logical: Vector2, wheel_fixed: bool, shadow_speaker := "") -> void:
	if _window:
		_window.project(shadow_speaker, time)
	_field.advance(delta, hero_logical, time)
	for table in _tables:
		table.advance(delta)
	for chest in _lockboxes:
		chest.advance(time)
	for event in _signals:
		event.advance(delta, time)
	if _waterwheel:
		_waterwheel.advance(delta, time, wheel_fixed)

	_craft.animate(time)


func _build_zhuojun_inn(winter: bool) -> void:
	var root := Node3D.new()
	root.name = "ZhuojunInn3D"
	add_child(root)
	var footprint := Inn.FLOOR
	var w := float(footprint.size.x)
	var d := float(footprint.size.y)
	var deck := Space3D.surface_y(District.Surface.BOARD)
	root.position = Space3D.rect_center(footprint, deck)
	var front := Space3D.rect_center(Inn.FRONT, deck) - root.position
	var side := Space3D.rect_center(Inn.SIDE, deck) - root.position
	var h := Inn.WALL_HEIGHT
	var entrance := float(Inn.FRONT.size.x)
	var passage := float(Inn.SIDE.size.y)
	var top := h - Inn.DOOR_HEIGHT
	var plank := _mats.material("wood_dark")
	var plaster := _mats.material("plaster_wall")
	var pane := _mats.material("window_glow")

	# 木地板由 Terrain3D 统一铺设，台基顶面留在地板以下。
	_box(root, Vector3(w, 0.16, d), Vector3(0, -0.10, 0), _mats.material("stone_wall"))
	_box(root, Vector3(w, h, 0.32), Vector3(0, h * 0.5, -d * 0.5 + 0.5), plaster)
	_craft.hall_wall(root, Vector3(0, 0, -d * 0.5 + 0.675), w - 0.72, h)
	_box(root, Vector3(0.32, h, d), Vector3(w * 0.5 - 0.5, h * 0.5, 0), plaster)
	var shell := Node3D.new()
	shell.name = "InnRoofShell"
	shell.position = root.position
	add_child(shell)
	for side_sign: float in [-1.0, 1.0]:
		var a := side.z + side_sign * passage * 0.5
		var b := side_sign * d * 0.5
		_box(root, Vector3(0.32, h, absf(b - a)), Vector3(side.x, h * 0.5, (a + b) * 0.5), plaster)
		var left := front.x + side_sign * entrance * 0.5
		var right := side_sign * w * 0.5
		var center := Vector3((left + right) * 0.5, h * 0.5, front.z)
		_box(shell, Vector3(absf(right - left), h, 0.32), center, plaster)
		_craft.sill(self, root.position + Vector3(center.x, 0, center.z), absf(right - left))
		_box(shell, Vector3(1.4, 0.95, 0.38), center + Vector3.UP * 0.25, pane)
		# 客栈的进深较浅，切顶时收起柱头与横梁，避免横木压住后柜的人物。
		for end: float in [left + side_sign * 0.15, right - side_sign * 0.22]:
			_craft.pillar(shell, Vector3(end, 0, front.z), h, 0.14, root)
		var support := Vector3(left + side_sign * 0.39, h - 0.24, front.z + 0.14)
		_box(shell, Vector3(0.58, 0.10, 0.14), support, plank)
		_craft.lamp(shell, support + Vector3(side_sign * 0.17, -0.05, 0), 1.04)
	_box(root, Vector3(0.42, top, passage), side + Vector3.UP * (h - top * 0.5), plank)
	_box(shell, Vector3(entrance, top, 0.36), front + Vector3.UP * (h - top * 0.5), plank)
	_pitched_roof(shell, Vector3.UP * h, w + 1.4, d + 1.5, 2.35, winter)
	_box(shell, Vector3(2.6, 0.56, 0.14), front + Vector3(0, h - 0.1, 0.22), plank)
	_box(shell, Vector3(2.35, 0.38, 0.10), front + Vector3(0, h - 0.1, 0.30), _mats.material("gold_trim"))
	var apron := Grid.TILE * 0.65
	cutaways[shell] = [
		Grid.bounds(footprint),
		Grid.bounds(Inn.FRONT).grow_individual(0, 0, 0, apron),
		Grid.bounds(Inn.SIDE).grow_individual(apron, 0, 0, 0),
	]


func _build_inn_furniture(item: District.Prop) -> void:
	var p := _ground(item)
	match item.index:
		0, 1, 2:
			_craft.inn_table(self, p, item.index)
		3, 4:
			_craft.counter(self, p, maxf(0.94, item.footprint.size.x - 0.05))
		5, 7:
			_craft.brazier(self, p)


func _build_hall(hall: District.Hall, winter: bool) -> void:
	if hall.kind == "command":
		_war_tent(hall)
		return
	var area := hall.floor_area
	var roof := JoineryHall.fit(self, hall, _mats, _craft)
	_pitched_roof(roof, Vector3.UP * JoineryHall.WALL_HEIGHT,
		area.size.x + 1.0, area.size.y + 1.0, 1.8, winter)
	_register_hall(roof, hall)


func _register_hall(roof: Node3D, hall: District.Hall) -> void:
	var entrance := Grid.bounds(hall.entrance())
	cutaways[roof] = [Grid.bounds(hall.floor_area), entrance.grow_individual(0, 0, 0, Grid.TILE * 0.6)]


## 广宗行辕与普通会堂共用同一套厅堂占地。只有蒙皮、梁架、投影和案下席毯不同。
func _war_tent(hall: District.Hall) -> void:
	var floor_area := hall.floor_area
	var width := float(floor_area.size.x)
	var depth := float(floor_area.size.y)
	var base := Space3D.rect_center(floor_area, Space3D.surface_y(District.Surface.BOARD))
	var gate := hall.entrance()
	var gate_x := Space3D.rect_center(gate).x - base.x
	var front := depth * 0.5 - 0.5
	var back := -front
	var h := 2.68
	var wall := Node3D.new()
	wall.position = base
	add_child(wall)
	var mantle := Node3D.new()
	mantle.position = base
	add_child(mantle)
	var silk := _mats.material("command_silk")
	var braid := _mats.material("valance")
	_box(wall, Vector3(width - 0.39, h, 0.19), Vector3(0, h * 0.5, back), silk)
	_box(wall, Vector3(width - 0.34, 0.24, 0.26), Vector3(0, h - 0.17, back + 0.07), braid)
	for i in 6:
		var x := (i / 5.0 - 0.5) * (width - 0.85)
		_craft.pillar(wall, Vector3(x, 0, back + 0.15), h, 0.099)
		if i in [1, 3, 4]:
			_craft.lamp(wall, Vector3(x, h, back + 0.39), 0.89)
	var edge := (width - 0.62) * 0.5
	for dir: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = base
		add_child(wing)
		_box(wing, Vector3(0.28, h, depth - 0.5), Vector3(dir * (width * 0.5 - 0.48), h * 0.5, 0), silk)
		var side := gate_x + dir * gate.size.x * 0.5
		var extent := absf(dir * edge - side)
		var x := (dir * edge + side) * 0.5
		_box(mantle, Vector3(extent, h, 0.24), Vector3(x, h * 0.5, front), silk)
		_box(mantle, Vector3(extent, 0.24, 0.36), Vector3(x, h - 0.18, front + 0.12), braid)
		_craft.pillar(mantle, Vector3(side + dir * 0.12, 0, front), h, 0.129)
		_craft.lamp(mantle, Vector3(side + dir * 0.4, h, front + 0.21))
	_box(mantle, Vector3(gate.size.x + 0.22, 0.34, 0.28), Vector3(gate_x, h - 0.1, front), braid)
	_tent_roof(mantle, Vector3.UP * h, width + 0.53, depth + 0.52, 2.92, "command_silk")
	_box(mantle, Vector3(0.16, 0.78, 0.16), Vector3.UP * (h + 3.0), _mats.material("gold_trim"))
	_register_hall(mantle, hall)
	var rug := Vector3(3.42, 0.009, depth - 1.72)
	_box(self, rug, base + Vector3(gate_x, 0.014, 0), _mats.material("navy_silk"))
	for x in [gate_x - 1.58, gate_x + 1.58]:
		_box(self, Vector3(0.055, 0.009, rug.z), base + Vector3(x, 0.025, 0), _mats.material("gold_trim"))


func _build_gallery(rect: Rect2, winter: bool) -> void:
	var cx := rect.get_center().x * Space3D.SCALE
	var cz := rect.get_center().y * Space3D.SCALE
	var w := rect.size.x * Space3D.SCALE
	var d := rect.size.y * Space3D.SCALE
	# Pillars along gallery corners.
	for sx in [-0.45, 0.45]:
		for sz in [-0.45, 0.45]:
			_box(self, Vector3(0.18, 2.35, 0.18), Vector3(cx + sx * w, 1.175, cz + sz * d), _mats.material("wood_dark"))
	var roof := Node3D.new()
	add_child(roof)
	_pitched_roof(roof, Vector3(cx, 2.38, cz), w + 0.4, d + 0.4, 0.85, winter)
	cutaways[roof] = [rect.grow(Grid.TILE * 0.4)]


func _build_prop(item: District.Prop, district: District) -> void:
	# Waterwheel landmark (Changshan village).
	if item.sheet == "market" and item.index == 9:
		_waterwheel = Waterwheel.new()
		add_child(_waterwheel)
		_waterwheel.build(district, item, _mats)
		return

	# Modular 3D buildings (houses, halls, military tents & watchtowers).
	if item.architecture:
		_build_modular_building(item, district.winter)
		return

	# Wooden fences / palisades.
	if item.sheet == "rail":
		_build_fence(item)
		return

	# Braziers & street lanterns.
	if (item.sheet == "props" and item.index == 12) or (item.sheet == "market" and item.index == 12):
		_build_lamp_or_brazier(item, item.sheet == "props")
		return

	# Military banners / flagpoles.
	if item.sheet == "props" and item.index == 14:
		_build_banner(_ground(item))
		return

	# Trees & general grounded 2D pixel foliage/props rendered as crisp shaded Sprite3D!
	var tex: Texture2D = _art.sheets.tile(item.sheet, item.index)
	if not tex:
		return
	var pos3 := _ground(item)
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.flip_h = item.flip
	sp.centered = false
	var tex_sz := tex.get_size()
	var target_h := item.size_m.y
	sp.pixel_size = target_h / maxf(1.0, tex_sz.y)
	sp.offset = Vector2(-tex_sz.x * 0.5, -(1.0 - item.contact) * tex_sz.y)
	sp.position = pos3
	sp.rotation_degrees = Vector3.ZERO
	add_child(sp)


func _ground(item: District.Prop) -> Vector3:
	return Space3D.to_3d(item.anchor, Space3D.ground_y(_district, item.anchor))


func _build_modular_building(item: District.Prop, winter: bool) -> void:
	if not item.supports.is_empty():
		_build_gate(item, winter)
		return
	var base := _ground(item)
	var w := item.size_m.x
	var d := item.size_m.y
	if item.footprint.has_area():
		base = Space3D.rect_center(item.footprint, base.y)
		w = float(item.footprint.size.x)
		d = float(item.footprint.size.y)

	if item.sheet == "iso_camp":
		match item.index:
			4:
				# Tall timber watchtower!
				_build_watchtower(base, w, d)
			2, 6, 7, 8:
				# Timber granary / quartermaster storehouse / kitchen shed.
				_build_han_house(base, w, d, 2.2, false, false, "wood_warm")
			_:
				# Main HQ tent (0) or soldier pitched tent (1, 3).
				_build_camp_tent(base, w, d, item.index == 0)
		return

	var is_hall := item.sheet in ["iso_halls", "iso_halls_winter"]
	if is_hall and item.index == 6:
		# Corner city bastion tower.
		_build_bastion(base, w, d, winter)
		return
	var wall_h := 2.9 if is_hall else 2.25
	var wall_key := "brick_wall" if is_hall else "plaster_wall"
	var door := _build_han_house(base, w, d, wall_h, winter, is_hall, wall_key)
	if not item.destination.is_empty():
		doorframes[item.destination] = door


func _build_han_house(pos: Vector3, w: float, d: float, h: float, winter: bool, grand: bool, wall_key: String,
		parent: Node3D = null) -> MeshInstance3D:
	var root := Node3D.new()
	root.position = pos
	var support := parent if parent != null else self
	support.add_child(root)
	# 地基与上层分组。屋身因遮挡淡出时，仍能分辨房基止于哪里。
	var plinth_h := 0.32 if grand else 0.16
	_box(support, Vector3(w + 0.3, plinth_h, d + 0.3), pos + Vector3.UP * (plinth_h * 0.5), _mats.material("stone_wall"))
	# Main wall body.
	_box(root, Vector3(w - 0.1, h, d - 0.1), Vector3(0, plinth_h + h * 0.5, 0), _mats.material(wall_key))
	# Corner timber pillars.
	for sx in [-0.48, 0.48]:
		for sz in [-0.48, 0.48]:
			_box(root, Vector3(0.22, h + 0.1, 0.22), Vector3(sx * w, plinth_h + h * 0.5, sz * d), _mats.material("wood_dark"))
	var door := _craft.facade(root, Vector3(0, plinth_h, d * 0.5), w, h, grand)
	# Pitched overhanging Han tile roof.
	_pitched_roof(root, Vector3(0, plinth_h + h, 0), w + 0.85, d + 0.85, 1.45 if grand else 1.05, winter)
	if grand:
		# Second-tier grand eaves + front red lanterns!
		_pitched_roof(root, Vector3(0, plinth_h + h + 1.05, 0), w * 0.72, d * 0.72, 1.1, winter)
	return door


func _build_camp_tent(pos: Vector3, w: float, d: float, is_hq: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var wall_h := 2.02 if is_hq else 1.26
	var ridge_h := 1.82 if is_hq else 1.32
	var cloth := "command_silk" if is_hq else "tent_canvas"
	var band := "valance" if is_hq else "wood_dark"
	var entry := "command_entry" if is_hq else "canvas_entry"
	_box(root, Vector3(w, wall_h, d), Vector3.UP * wall_h * 0.5, _mats.material(cloth))
	_box(root, Vector3(w + 0.045, 0.14, d + 0.045), Vector3.UP * 0.07, _mats.material("wood_dark"))
	var door := minf(2.72 if is_hq else 1.52, w * 0.64)
	_box(root, Vector3(door, wall_h * 0.99, 0.085), Vector3(0, wall_h * 0.5, d * 0.5), _mats.material(entry))
	var divisions := maxi(2, roundi(w / 1.2))
	for i in divisions + 1:
		var x := w * (float(i) / divisions - 0.5)
		if absf(x) > door * 0.5:
			_box(root, Vector3(0.056, wall_h, 0.078), Vector3(x, wall_h * 0.50, d * 0.5), _mats.material("straw"))
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			_box(root, Vector3(0.12, wall_h + 0.1, 0.12), Vector3(w * sx * 0.496, wall_h * 0.5, d * sz * 0.495), _mats.material("wood_dark"))
		if is_hq:
			_craft.lamp(root, Vector3(sx * (door * 0.5 + 0.22), wall_h, d * 0.5 + 0.13), 0.85)
	_tent_roof(root, Vector3.UP * wall_h, w + 0.35, d + 0.35, ridge_h, cloth)
	for i in divisions:
		var cx := w * ((i + 0.5) / divisions - 0.5)
		_box(root, Vector3(w / divisions, 0.28 if is_hq else 0.08, 0.11),
			Vector3(cx, wall_h - 0.05, d * 0.5 + 0.10), _mats.material(band))
	if is_hq:
		_box(root, Vector3(0.12, 0.62, 0.12), Vector3.UP * (wall_h + ridge_h + 0.09), _mats.material("gold_trim"))


func _build_watchtower(pos: Vector3, w: float, d: float) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var tw := minf(2.4, w * 0.6)
	var td := minf(2.4, d * 0.6)
	for sx in [-0.45, 0.45]:
		for sz in [-0.45, 0.45]:
			_box(root, Vector3(0.22, 4.2, 0.22), Vector3(sx * tw, 2.1, sz * td), _mats.material("wood_dark"))
	_box(root, Vector3(tw + 0.4, 0.18, td + 0.4), Vector3(0, 2.8, 0), _mats.material("wood_warm"))
	_box(root, Vector3(tw + 0.45, 0.55, 0.12), Vector3(0, 3.15, td * 0.5 + 0.16), _mats.material("wood_warm"))
	_pitched_roof(root, Vector3(0, 4.15, 0), tw + 1.0, td + 1.0, 0.95, false)


func _build_gate(item: District.Prop, winter: bool) -> void:
	var camp := item.sheet == "iso_camp"
	var root := Node3D.new()
	add_child(root)
	var first: Rect2i = item.supports.front()
	var last: Rect2i = item.supports.back()
	var span := first.merge(last)
	root.position = Space3D.rect_center(span, _ground(item).y)
	var w := float(span.size.x)
	var clear := 3.3 if camp else 3.7
	for pier in item.supports:
		# 左右门墩和上部城楼分别采样。穿过门洞时，远侧墩墙与灯笼应保留。
		var flank := Node3D.new()
		flank.position = root.position
		add_child(flank)
		var size := Vector3(0.32, 3.6, 0.32) if camp else Vector3(pier.size.x, clear + 0.25, pier.size.y)
		var at := Space3D.rect_center(pier, root.position.y + size.y * 0.5) - root.position
		_box(flank, size, at, _mats.material("wood_dark" if camp else "stone_wall"))
		if not camp:
			var inset := signf(at.x) * (size.x * 0.5 - 0.15)
			var timber := Vector3(at.x - inset, 0, size.z * 0.5 + 0.03)
			_craft.pillar(flank, timber, clear + 0.1, 0.17)
			if not item.pennant.is_empty():
				var sign_x := timber.x + signf(at.x) * minf(size.x * 0.315, 0.848)
				var fabric := Vector3(sign_x, clear * 0.442, size.z * 0.5 + 0.145)
				var width := minf(0.879, size.x * 0.326)
				Inlay.hang(flank, _mats, fabric, Vector2(width, 1.394), item.pennant)
				for end: float in [-1.0, 1.0]:
					_box(flank, Vector3(width + 0.165, 0.057, 0.131),
						fabric + Vector3.UP * 0.702 * end, _mats.material("wood_warm"))
			if item.paired_lamps:
				var p := Vector3(at.x, 2.63, size.z * 0.5 + 0.15)
				_box(flank, Vector3(0.11, 0.12, 0.63), p, _mats.material("wood_dark"))
				_craft.lamp(flank, p + Vector3(0, 0, 0.25), 1.11)
			_box(self, Vector3(size.x + 0.04, 0.28, size.z + 0.05), root.position + Vector3(at.x, 0.14, 0), _mats.material("stone_coping"))
	if camp:
		_box(root, Vector3(w + 0.3, 0.32, 0.42), Vector3.UP * 3.3, _mats.material("wood_dark"))
		_box(root, Vector3(w * 0.45, 0.48, 0.46), Vector3(0, 3.35, 0.04), _mats.material("banner_red"))
	else:
		_box(root, Vector3(w, 0.75, 2.3), Vector3.UP * (clear + 0.375), _mats.material("stone_wall"))
		_box(root, Vector3(w + 0.36, 0.18, 2.48), Vector3.UP * clear, _mats.material("wood_dark"))
		_box(root, Vector3(3.7, 0.41, 0.18), Vector3(0, clear + 0.27, 1.19), _mats.material("cloud_lintel"))
		_build_han_house(Vector3.UP * (clear + 0.75), w * 0.88, 2.1, 1.75, winter, true, "brick_wall", root)


func _build_bastion(pos: Vector3, w: float, d: float, winter: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_box(root, Vector3(w, 3.2, d), Vector3(0, 1.6, 0), _mats.material("stone_wall"))
	_build_han_house(Vector3.UP * 3.2, w * 0.85, d * 0.85, 1.6, winter, false, "wood_dark", root)


func _build_fence(item: District.Prop) -> void:
	var pos := _ground(item)
	var vertical := item.index == 1
	var w := 0.18 if vertical else maxf(1.0, float(item.footprint.size.x))
	var d := 1.05 if vertical else 0.18
	_box(self, Vector3(w, 0.12, d), pos + Vector3(0, 0.72, 0), _mats.material("wood_warm"))
	_box(self, Vector3(w, 0.12, d), pos + Vector3(0, 0.36, 0), _mats.material("wood_warm"))
	if vertical:
		for sz in [-0.42, 0.42]:
			_box(self, Vector3(0.16, 0.96, 0.16), pos + Vector3(0, 0.48, sz), _mats.material("wood_dark"))
	else:
		for sx in [-w * 0.42, 0.0, w * 0.42]:
			_box(self, Vector3(0.16, 0.96, 0.16), pos + Vector3(sx, 0.48, 0), _mats.material("wood_dark"))


func _build_lamp_or_brazier(item: District.Prop, fire: bool) -> void:
	var pos := _ground(item)
	if fire:
		_craft.brazier(self, pos)
	else:
		_craft.pillar(self, pos, 2.6, 0.08)
		_box(self, Vector3(0.76, 0.11, 0.14), pos + Vector3(0.25, 2.38, 0), _mats.material("wood_dark"))
		_craft.lamp(self, pos + Vector3(0.46, 2.36, 0))


func _build_banner(pos: Vector3) -> void:
	_box(self, Vector3(0.12, 3.2, 0.12), pos + Vector3(0, 1.6, 0), _mats.material("wood_dark"))
	var cloth := "crane_flag"
	match _district.id:
		"changshe_outskirts", "guangzong_front", "wancheng": cloth = "sun_flag"
		"yangren", "changan", "chenliu_bridge": cloth = "tiger_flag"
		"suanzao": cloth = ["tiger_flag", "crane_flag", "sun_flag"][_flag_count % 3]
	var fabric := PlaneMesh.new()
	fabric.orientation = PlaneMesh.FACE_Z
	fabric.size = Vector2(1.29, 1.08)
	fabric.subdivide_width = 10
	fabric.subdivide_depth = 3
	var flag := MeshInstance3D.new()
	flag.mesh = fabric
	flag.position = pos + Vector3(fabric.size.x * 0.5, 2.54, 0)
	var shader := ShaderMaterial.new()
	shader.shader = Banner
	shader.set_shader_parameter("brocade", _mats.texture(cloth))
	shader.set_shader_parameter("phase", _flag_count * 2.19)
	flag.material_override = shader
	flag.extra_cull_margin = 0.38
	add_child(flag)
	_flag_count += 1


func _pitched_roof(parent: Node3D, base_center: Vector3, w: float, d: float, h: float, winter: bool) -> void:
	var roof := MeshInstance3D.new()
	roof.mesh = Roof.make(w, d, h)
	roof.position = base_center
	roof.material_override = _mats.material("roof_snow" if winter else "roof_tile")
	parent.add_child(roof)
	var ridge := maxf(0.22, w * 0.5 - minf(w * 0.305, d * 0.18))
	var outer := _mats.material("snow_coping" if winter else "wood_dark")
	var fascia := _mats.material("carved")
	_box(parent, Vector3(ridge * 2.0 + 0.3, 0.17, 0.22), base_center + Vector3.UP * (h + 0.04), outer)
	for side: float in [-1, 1]:
		var horn := _box(parent, Vector3(0.49, 0.15, 0.22), base_center + Vector3(side * (ridge + 0.17), h + 0.13, 0), outer)
		horn.rotation.z = side * 0.57
		_box(parent, Vector3(w - 0.34, 0.11, 0.18), base_center + Vector3(0, -0.035, side * (d * 0.5 - 0.14)), fascia)
		_box(parent, Vector3(0.18, 0.11, d - 0.34), base_center + Vector3(side * (w * 0.5 - 0.14), -0.035, 0), fascia)


func _tent_roof(parent: Node3D, base_center: Vector3, w: float, d: float, h: float, mat_key: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var hd := d * 0.5
	var fl := Vector3(-hw, 0, hd)
	var fr := Vector3(hw, 0, hd)
	var br := Vector3(hw, 0, -hd)
	var bl := Vector3(-hw, 0, -hd)
	var apex := Vector3(0, h, 0)
	_tri(st, fl, apex, fr)
	_tri(st, fr, apex, br)
	_tri(st, br, apex, bl)
	_tri(st, bl, apex, fl)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.position = base_center
	mesh.material_override = _mats.material(mat_key)
	parent.add_child(mesh)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_uv(Vector2(a.x * 0.4, a.z * 0.4 + a.y * 0.4)); st.add_vertex(a)
	st.set_uv(Vector2(b.x * 0.4, b.z * 0.4 + b.y * 0.4)); st.add_vertex(b)
	st.set_uv(Vector2(c.x * 0.4, c.z * 0.4 + c.y * 0.4)); st.add_vertex(c)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)
	return m
