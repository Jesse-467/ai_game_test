extends Control
## The entire explorable district lives in a 3D SubViewport (HD-2D stage),
## keeping Camera3D transforms independent of the fixed-size battle, menu and dialogue canvas.
const Regions = preload("res://core/region_catalog.gd")
const Seasons = preload("res://core/seasons.gd")
const CameraRig3D = preload("res://world/view3d/camera_rig3d.gd")
const WorldStage3D = preload("res://world/view3d/world_stage3d.gd")
const Doorways = preload("res://world/doorways.gd")
const Location = preload("res://world/location.gd")
const Grid = preload("res://world/grid.gd")
const Exploration = preload("res://world/exploration.gd")
const Navigation = preload("res://world/navigation.gd")
const District = preload("res://world/district.gd")
const Traveler = preload("res://world/traveler.gd")
const Labels = preload("res://world/view/labels.gd")
const Life = preload("res://world/life.gd")
const Interactions = preload("res://world/interaction.gd")
const Night = preload("res://world/night_watch.gd")
const Changshe = preload("res://world/regions/changshe_outskirts.gd")
const Weather = preload("res://ui/weather.gd")
const Library = preload("res://art/art_library.gd")

signal interact(actor: Dictionary)
signal cross_threshold(target: String)
signal too_far
signal status_changed(text: String)
signal area_changed(title: String, note: String)

var district: District
var direction_hidden := {}
var direction_frozen := false
var direction_flags: Dictionary:
	get: return _state.get("worldFlags", {})
var exploration := Exploration.new()
var actions := Interactions.new()
var doors := Doorways.new()
var hero := Traveler.new()
## 宿主可补充一个已处理死区的模拟方向。地区不持有手柄设备或用户偏好。
var movement_input: Callable
var _stage3d := WorldStage3D.new()
var camera: CameraRig3D
var labels := Labels.new()
var watch := Night.new()
var navigation: Navigation
var paused := true:
	set(value):
		if paused == value:
			return
		paused = value
		labels.visible = not value
		if value:
			hero.stop()
			actions.hovered = {}
			mouse_default_cursor_shape = CURSOR_ARROW
		else:
			clear_held_movement()

var _waiting_for_release := false
var _ground: Location
var _viewport: SubViewport
var _weather := Weather.new()
var _life := Life.new()
var _art: Library
var _story
var _state: Dictionary
var _location: Dictionary
var _last_cell := Vector2i(-1, -1)
var _time := 0.0
var _notice := ""
var _area_note := ""
var _status := ""
var _denied := -10.0


func _init() -> void:
	camera = _stage3d.camera
	actions.caption_for = _stage3d.prop_caption


## 只给导演当时在队的名字。后备也能入镜，离队者和临时助阵不会混入。
func travelling_company() -> PackedStringArray:
	var names := PackedStringArray()
	for member in _state.get("party", []):
		names.append(member.id)
	return names


func driver_head() -> Vector2:
	var head := _stage3d.procession.caller_head()
	if not head.is_finite() or camera.is_position_behind(head):
		return Vector2.INF
	return camera.unproject_position(head)


func stage_cue(part: String) -> void:
	_stage3d.cue(part)


func world_to_screen(logical_pos: Vector2, height: float = 1.1) -> Vector2:
	return camera.project(logical_pos, height)


func setup(art: Library, story) -> void:
	_art = art
	_story = story
	var container := SubViewportContainer.new()
	container.texture_filter = TEXTURE_FILTER_LINEAR
	container.mouse_filter = MOUSE_FILTER_IGNORE
	container.stretch = true
	add_child(container)
	container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var viewport := SubViewport.new()
	viewport.name = "District"
	viewport.size = Vector2i(size) if size.x > 0 and size.y > 0 else Vector2i(1440, 810)
	viewport.disable_3d = false
	viewport.gui_disable_input = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.use_occlusion_culling = false
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	container.add_child(viewport)
	_viewport = viewport
	viewport.add_child(_stage3d)
	camera.make_current()
	for layer in [_weather, labels]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()


func enter(location: Dictionary, state: Dictionary, return_from := "") -> void:
	_location = location
	_state = state
	if is_instance_valid(_ground):
		_viewport.remove_child(_ground)
		_ground.queue_free()
	var source: PackedScene = load(location.scene)
	_ground = source.instantiate()
	_ground.position = Vector2.ZERO
	# 场景节点只提供蓝图与可编辑标记。3D 舞台负责所有实景显示。
	_ground.visible = false
	_viewport.add_child(_ground)
	_viewport.move_child(_ground, 0)
	district = _ground.build(location, Seasons.map_season(state), _art)
	navigation = Navigation.new(district.blocked)
	doors.build(location, district)
	if not return_from.is_empty():
		var outside := doors.return_point(return_from)
		if outside.is_finite():
			state.playerPos.x = outside.x
			state.playerPos.y = outside.y
			state.playerPos.facing = Grid.Facing.SOUTH
	exploration.enter(state, navigation)
	_sync_obstacles()
	_life.setup(location, state, navigation, district)
	_stage3d.configure(district, hero, _art, state, watch)
	labels.configure(camera, hero, district, actions, _life.town, watch, navigation.clear_sight)
	labels.visible = not paused
	_notice = ""
	_status = ""
	status_changed.emit("")
	_last_cell = Vector2i(-1, -1)
	camera.release()
	hero.arrive(state.playerPos, navigation)
	camera.snap(hero.position, size)
	refresh()
	show()
	_present(0.0)


func _sync_obstacles() -> void:
	_ground.sync_inventory(_state.openedChests, navigation)
	for area in district.breakaways:
		var record: Dictionary = district.breakaways[area]
		var broken: bool = _state.worldFlags.get(record.flag, false)
		if record.broken != broken:
			record.broken = broken
			var gap: Rect2i = record.gap
			district.paint(gap, District.Surface.WATER if broken else District.Surface.BOARD, broken)
			_sync_passage(gap)
	for gate in district.passages:
		var locked := not bool(_state.worldFlags.get(gate.flag, false))
		var rect: Rect2i = gate.area
		if gate.get("locked", null) == locked:
			continue
		gate.locked = locked
		district.movable(rect, locked)
		_sync_passage(rect)


func _sync_passage(rect: Rect2i) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell := Vector2i(x, y)
			navigation.set_obstacle(cell, district.blocked[Grid.index(cell)] != 0)
	exploration.revision += 1


func refresh() -> void:
	_sync_obstacles()
	_stage3d.actors.search_area = _story.search_area()
	actions.refresh(_location, _story, navigation.clear_sight, watch, camera, _stage3d.hit_prop)
	doors.offer(actions.points, _state)
	var standing := Interactions.standing_people(actions.points)
	hero.clearance.watch(standing, navigation)
	_life.escort.watch(standing)
	_life.town.refresh_story()
	labels.invalidate()
	exploration.observe(hero.position, actions.points)
	watch.refresh(_state, district)
	actions.scan(hero.position, _life.town.people)
	_stage3d.sync(actions.points, _time, watch.wind)
	_weather.gust = watch.wind
	_weather.changshe_fires = 0
	if district.id == "changshe_outskirts" and district.season == "T2" and watch.wind:
		for flag in Changshe.FIRE_SITES.values():
			_weather.changshe_fires += int(_state.worldFlags.get(flag, false))
	_weather.climate = _stage3d.weather
	_update_surroundings()


func relocate(tile: Vector2i) -> void:
	var point := navigation.stand(tile)
	_state.playerPos.x = point.x
	_state.playerPos.y = point.y
	hero.arrive(_state.playerPos, navigation)
	camera.snap(hero.position, size)
	_last_cell = Vector2i(-1, -1)
	actions.scan(hero.position, _life.town.people)
	_update_surroundings()


func _process(delta: float) -> void:
	if not district or not is_visible_in_tree():
		return
	if not direction_frozen:
		_time += delta
	if not paused:
		_explore(delta)
	_present(delta)


## 翻页时按住的方向键不能在合页后接着带人物走。只有原键归零才交还给行走层。
func clear_held_movement() -> void:
	_waiting_for_release = not Traveler.input_axes().is_zero_approx()


func _walking_input() -> Vector2:
	var axes := Traveler.input_axes()
	if _waiting_for_release:
		if not axes.is_zero_approx():
			return Vector2.ZERO
		_waiting_for_release = false
	if axes.is_zero_approx() and movement_input.is_valid():
		axes = movement_input.call()
	return axes


func _explore(delta: float) -> void:
	_life.tick(delta, hero.position, camera.area())
	var axes := _walking_input()
	hero.tick(delta, axes, _story.allows_step)
	if hero.contained and _time - _denied >= 7.5:
		var reason: String = _story.deny_reason()
		if not reason.is_empty():
			labels.say(reason)
			_denied = _time
	var cell := Grid.cell(hero.position)
	if cell != _last_cell:
		_stage3d.actors.search_area = _story.search_area()
		_last_cell = cell
		exploration.observe(hero.position, actions.points)
		_update_surroundings()
	if _story.approach(cell, hero.position, navigation.clear_sight, delta):
		hero.stop()
		return
	var note: String = _story.status_line()
	if _status != note:
		_status = note
		status_changed.emit(note)
	if watch.step(delta, hero.position, navigation, camera.area()) and _story.detected():
		hero.stop()
		return
	var threshold := doors.step(hero.position, axes, _state)
	if not threshold.is_empty():
		_dispatch(threshold)
		return
	actions.scan(hero.position, _life.town.people)


func _present(delta: float) -> void:
	camera.track(hero.position, delta)
	_stage3d.actors.direction_hidden = direction_hidden
	_stage3d.advance(delta, _time, hero, actions.points, _life, watch, {} if paused else actions.nearest)
	_weather.cover(district.rooms, camera)
	if not paused:
		_update_pointer()
	labels.advance(0.0 if paused else delta)


## 使用已完成本帧跟随与缩放的镜头。悬停在 HUD 上时不点亮它背后的物件。
func _update_pointer() -> void:
	if get_viewport().gui_get_hovered_control() != self:
		actions.hovered = {}
	else:
		actions.hovered = _pick(get_local_mouse_position())
	mouse_default_cursor_shape = CURSOR_ARROW if actions.hovered.is_empty() else CURSOR_POINTING_HAND


func _pick(at: Vector2) -> Dictionary:
	var label := labels.hit(at)
	return actions.hit(_stage3d.pointer(at), _life.town.people) if label.is_empty() else label


func _update_surroundings() -> void:
	var nearest := ""
	var note := Regions.display_description(_location, _state)
	var distance := 260.0 * 260.0
	nearest = Regions.display_region(_location, _state)
	for site in district.marks:
		if not exploration.seen(site.cell):
			continue
		var squared := hero.position.distance_squared_to(Grid.middle(site.cell))
		if squared < distance and exploration.in_sight(hero.position, Grid.middle(site.cell)):
			distance = squared
			note = site.text
			nearest = site.name
	if nearest != _notice or note != _area_note:
		_notice = nearest
		_area_note = note
		area_changed.emit(nearest, note)


func _gui_input(event: InputEvent) -> void:
	if paused or not event is InputEventMouseButton or not event.pressed:
		return
	accept_event()
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: camera.scroll(1)
		MOUSE_BUTTON_WHEEL_DOWN: camera.scroll(-1)
		MOUSE_BUTTON_LEFT:
			var actor := _pick(event.position)
			if not actor.is_empty():
				_dispatch(actor)


func reset_zoom() -> void:
	if not paused:
		camera.user_zoom = CameraRig3D.DEFAULT_ZOOM


func cycle_nearby() -> void:
	if not paused:
		actions.cycle()


func interact_nearby() -> void:
	if not paused and not actions.nearest.is_empty():
		_dispatch(actions.nearest)


func _dispatch(actor: Dictionary) -> void:
	if not actor.get("manual", true):
		return
	if hero.position.distance_to(actor.pos) > Interactions.reach(actor) or not navigation.clear_sight(hero.position, actor.pos):
		too_far.emit()
		return
	hero.stop()
	if not actor.has("resident") and actions.find(actor.id).is_empty():
		return
	if actor.has("portal"):
		cross_threshold.emit(actor.portal)
		return
	camera.focus(actor.pos)
	_life.town.focus(actor.id)
	interact.emit(actor)
	_life.town.focus()
	if not paused:
		camera.release()
