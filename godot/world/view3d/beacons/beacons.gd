@tool
extends Node3D
## 后续地图的环境层。由同一世界时钟驱动，仅读取剧情、取景框和已烘焙蓝图。
const District = preload("res://world/district.gd")
const Grid = preload("res://world/grid.gd")
const Materials = preload("res://world/view3d/pixel_materials.gd")
const Weather = preload("res://world/scene_weather.gd")
const Space = preload("res://world/view3d/space3d.gd")
const Rig = preload("res://world/view3d/camera_rig3d.gd")
const Palette = preload("res://world/view3d/beacons/palette.gd")
const Lantern = preload("res://world/view3d/beacons/lantern.gd")
const Plume = preload("res://world/view3d/beacons/plume.gd")
const Sites = preload("res://world/view3d/beacons/sites.gd")
const Trace = preload("res://world/view3d/beacons/water_trace.gd")
const Decoy = preload("res://world/view3d/beacons/decoy.gd")
const Find = preload("res://world/view3d/beacons/temple_find.gd")
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
const CampFire = preload("res://world/view3d/beacons/camp_fire.gd")
const Standard = preload("res://world/view3d/beacons/grass_standard.gd")
const Workshop = preload("res://world/view3d/contraptions/workshop.gd")
const SEASON := {
	"changshe_outskirts": "T2", "wancheng": "T3", "yangren": "T6", "luoyang_ruins": "T6", "changan": "T7"
}

var _palette: Palette
var _district: District
var _lamp: Lantern
var _water: Trace
var _decoy: Decoy
var _standard_flag: Standard
var _finds: Array[Find] = []
var _taking: Array[Find] = []
var _plumes: Array[Plume] = []
var _live: Array[Plume] = []


func build(district: District, mats: Materials) -> void:
	_reset()
	if SEASON.get(district.id) != district.season:
		return
	_district = district
	if not _palette:
		_palette = Palette.new()
	if district.id == "changshe_outskirts":
		_camp(mats)
	elif district.id == "luoyang_ruins":
		_traces(mats)
	elif district.id == "yangren":
		_standard(mats)
	var source := Sites.new(district)
	if source.piers.size() >= 2:
		var light := Lantern.new()
		if light.build(self, district, mats, source.piers):
			add_child(light)
			_lamp = light
		else:
			light.free()
	if source.pipe.has_area():
		var trace := Trace.new()
		if trace.build(district, _palette, source.pipe):
			add_child(trace)
			_water = trace
		else:
			trace.free()
	for spot in source.spots:
		var column := Plume.new()
		column.build(_palette, spot.at, spot.kind, spot.wind)
		_plumes.append(column)
		add_child(column)


func _camp(mats: Materials) -> void:
	for mark in _district.landmarks:
		if mark.kind == "beacon_pier":
			_standard_flag = Standard.new()
			_standard_flag.build(_district, mark.area, mats)
			add_child(_standard_flag)
			continue
		var id := String(mark.kind).trim_prefix("rig_")
		if id not in Changshe.FIRE_SITES:
			continue
		var tile := _district.point(id)
		if not Grid.BOUNDS.encloses(mark.area) or not mark.area.has_point(tile) or not _district.blocked[Grid.index(tile)]:
			continue
		# 地面与可点选的实体使用同一个蓝图矩形，火势只跟本处标记。
		var foot := Grid.bounds(mark.area).get_center()
		var root := Space.to_3d(foot, Space.ground_y(_district, foot) + 0.196)
		var plume := CampFire.new()
		plume.ignite_on(_palette, root, id)
		_plumes.append(plume)
		add_child(plume)


func _traces(mats: Materials) -> void:
	var kit := Workshop.new(mats)
	for id: String in Find.FLAGS:
		if id not in _district.scene_props:
			continue
		var piece := Find.new()
		if not piece.build(_district, id, kit):
			piece.free()
			continue
		_finds.append(piece)
		add_child(piece)
	kit.flush()


func _standard(mats: Materials) -> void:
	for mark in _district.landmarks:
		if mark.kind != "beacon_pier" or mark.get("site", "") != Decoy.SITE:
			continue
		var pole := Decoy.new()
		if pole.build(_district, mark, mats, _palette):
			_decoy = pole
			add_child(pole)
		else:
			pole.free()
		return


func _reset() -> void:
	_district = null
	_lamp = null
	_water = null
	_decoy = null
	_standard_flag = null
	_taking.clear()
	_finds.clear()
	_live.clear()
	_plumes.clear()
	for old in get_children():
		remove_child(old)
		old.queue_free()


func sync(flags: Dictionary) -> void:
	if not _district:
		return
	var weather := Weather.resolve(_district, flags)
	if _lamp:
		_lamp.sync(weather, flags.get("FLAG_CHANGAN_SAVED", false))
	if _water:
		_water.sync(flags)
	if _decoy:
		_decoy.sync(flags)
	if _standard_flag:
		_standard_flag.sync(flags)
	_taking.clear()
	for item in _finds:
		item.sync(flags)
		if item.moving():
			_taking.append(item)
	_live.clear()
	for column in _plumes:
		column.sync(flags, weather)
		if column.active():
			_live.append(column)


func advance(delta: float, time: float, area: Rect2) -> void:
	if _lamp:
		_lamp.advance(delta, time, area)
	if _water:
		_water.advance(delta, time, area)
	if _decoy:
		_decoy.advance(delta, time, area)
	if _standard_flag:
		_standard_flag.advance(delta, time, area)
	for i in range(_taking.size() - 1, -1, -1):
		var piece := _taking[i]
		piece.advance(delta, time, area)
		if not piece.moving():
			_taking.remove_at(i)
	if _live.is_empty():
		return
	var eye := Vector3.INF
	var focus := Vector3.INF
	if is_inside_tree():
		var lens := get_viewport().get_camera_3d() as Rig
		if lens:
			eye = lens.global_position
			var target := lens.target_logical
			focus = Space.to_3d(target, Space.ground_y(_district, target))
	for i in range(_live.size() - 1, -1, -1):
		var column := _live[i]
		column.advance(delta, time, area, eye, focus)
		if not column.active():
			_live.remove_at(i)
