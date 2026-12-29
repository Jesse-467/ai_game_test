extends Node2D
## 单独打开地区时直接进入 HD-2D 自由漫游。使用同一套 3D 舞台、移动、居民和家畜，
## 不创建剧情会话，既不读取也不写入存档。主线始终由 main.tscn 进入。
const Grid = preload("res://world/grid.gd")
const WorldStage3D = preload("res://world/view3d/world_stage3d.gd")
const CameraRig3D = preload("res://world/view3d/camera_rig3d.gd")
const Clearance = preload("res://world/foot_clearance.gd")
const Traveler = preload("res://world/traveler.gd")
const Life = preload("res://world/life.gd")
const Navigation = preload("res://world/navigation.gd")
const Night = preload("res://world/night_watch.gd")
const Library = preload("res://art/art_library.gd")
const District = preload("res://world/district.gd")
const Labels = preload("res://world/view/labels.gd")
const Interactions = preload("res://world/interaction.gd")
const Weather = preload("res://ui/weather.gd")
const Recording = preload("res://app/recording.gd")
const Ink = preload("res://ui/ink.gd")

const START := {
	"zhuojun_inn": Vector2i(47, 33), "changshan_village": Vector2i(46, 36),
	"guangzong_camp": Vector2i(47, 31)
}
const LOCALS := {
	"yantai_academy": ["academy_tutor", "academy_books"],
	"jisheng_hall": ["jisheng_doctor"], "zhuo_office": ["zhuo_notice", "zhuo_clerk"],
	"zhuojun_inn": ["su_qingyi", "innkeeper", "inn_merchant", "daoist_wanderer", "t0_hot_tea", "t0_poison_wine"],
	"changshan_village": ["t1_zhaoyun", "t1_tiezhu", "t1_millet"],
	"guangzong_camp": ["t1_luzhi", "t1_moheng", "camp_quartermaster", "t1_medic"]
}

var _hero := Traveler.new()
var _stage3d := WorldStage3D.new()
var _camera: CameraRig3D
var _life := Life.new()
var _night := Night.new()
var _labels := Labels.new()
var _weather := Weather.new()
var _land: District
var _recording := false
var _names := Interactions.new()
var _cast: Array[Dictionary] = []
var _time := 0.0
var _panning := false


func open(land: District, location: Dictionary, season: String, art: Library, landmark := "") -> void:
	_land = land
	_camera = _stage3d.camera
	_recording = Recording.plates_only()
	if _recording:
		Recording.isolate(get_window())
		set_process_unhandled_input(false)
	var nav := Navigation.new(land.blocked)
	var entry := Vector2i(location.spawn.x, location.spawn.y)
	var target: Vector2i = START.get(land.id, entry)
	if not landmark.is_empty():
		var found := false
		for mark in land.marks:
			if mark.name == landmark:
				target = mark.cell
				found = true
				break
		if not found and _recording:
			push_warning("未找到这处时节地标，使用地区入口。%s · %s · %s" % [land.id, season, landmark])
	for site in location.npcs:
		if land.id in LOCALS and site.id not in LOCALS[land.id]:
			continue
		if land.id not in LOCALS and not site.get("preview", _public_figure(site, season)):
			continue
		var actor: Dictionary = site.duplicate()
		actor.pos = site.get("pos", Grid.at(site.x, site.y))
		actor.badge = site.get("badge", "")
		actor.manual = true
		actor.objective = false
		_cast.append(actor)
	var people := Interactions.standing_people(_cast)
	var start := Clearance.vista(nav, target, people)
	var state := {
		"currentSeason": season, "currentMapId": land.id, "openedChests": {}, "worldFlags": {},
		"playerPos": {"x": start.x, "y": start.y}
	}
	_hero.arrive(state.playerPos, nav)
	_hero.clearance.watch(people, nav)
	_life.setup(location, state, nav, land)
	_life.escort.watch(people)

	var layer := CanvasLayer.new()
	add_child(layer)
	var container := SubViewportContainer.new()
	container.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.stretch = true
	layer.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := SubViewport.new()
	vp.name = "District"
	vp.size = Vector2i(get_viewport().get_visible_rect().size)
	vp.disable_3d = false
	vp.gui_disable_input = true
	vp.msaa_3d = Viewport.MSAA_2X
	container.add_child(vp)
	vp.add_child(_stage3d)

	_stage3d.configure(land, _hero, art, state, _night)
	_stage3d.sync(_cast, _time)
	_camera.make_current()
	_camera.snap(start, Vector2(vp.size))

	for child in [_weather, _labels]:
		layer.add_child(child)
		child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather.climate = _stage3d.weather
	_labels.theme = Ink.make_theme()
	_names.points = _cast
	_names.caption_for = _stage3d.prop_caption
	_labels.configure(_camera, _hero, land, _names, _life.town, _night, nav.clear_sight)


## F6 只陈列当前时节的常驻人物。未触发的敌人、囚徒和隐蔽证物留给正式剧情。
static func _public_figure(site: Dictionary, season: String) -> bool:
	if site.get("hidden", false) or site.get("isProp", false) or not site.id.begins_with(season.to_lower() + "_"):
		return false
	return site.id in ["t2_messenger", "t2_xun_yu", "t2_guo_jia", "t2_scholar", "t2_wine_vendor",
		"t2_supplier", "t2_storyteller", "t2_buyer", "t2_dianwei", "t3_scribe", "t3_huangfu",
		"t3_sun_jian", "t4_supplier", "t4_wang_yue", "t4_shi_a", "t4_cai_yong", "t4_court_watch",
		"t4_taishi", "t4_desk", "t5_cao", "t6_cao", "t6_merchant", "t6_sun", "t7_supplier",
		"t7_jiaxu_tea", "t7_wang_yun"]


func _process(delta: float) -> void:
	if not _land:
		return
	_time += delta
	var axis := Vector2.ZERO if _recording else Traveler.input_axes()
	if not axis.is_zero_approx():
		_panning = false
	_hero.tick(delta, axis)
	_camera.track(_hero.position, delta, _panning)
	_life.tick(delta, _hero.position, _camera.area())
	_stage3d.advance(delta, _time, _hero, _cast, _life, _night)
	_weather.cover(_land.rooms, _camera)
	_labels.advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_HOME:
		_panning = false
		_camera.user_zoom = CameraRig3D.DEFAULT_ZOOM
		return
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_LEFT):
		_panning = true
		var padding := Vector2.ONE * Grid.TILE * 2
		var drag := _camera.from_screen(event.position) - _camera.from_screen(event.position - event.relative)
		var next := _camera.target_logical - drag
		_camera.target_logical = next.clamp(padding, Vector2(Grid.EXTENT) - padding)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera.scroll(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.scroll(-1)
