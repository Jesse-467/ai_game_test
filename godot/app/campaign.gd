extends Control
## Composition root for one playthrough. Narrative data, simulation, player
## controls and persistence are injected into independent subsystems here.
const Ink = preload("res://ui/ink.gd")
const World = preload("res://world/world.gd")
const Director = preload("res://direction/director.gd")
const Regions = preload("res://core/region_catalog.gd")
const Epilogue = preload("res://app/epilogue.gd")
const Legacy = preload("res://core/legacy.gd")
const Seasons = preload("res://core/seasons.gd")
const Grid = preload("res://world/grid.gd")
const Story = preload("res://story/story.gd")
const Battle = preload("res://battle/battle.gd")
const Menus = preload("res://menus/menus.gd")
const Dining = preload("res://dining/dining.gd")
const HUD = preload("res://ui/hud.gd")
const Dialogue = preload("res://ui/dialogue.gd")
const Map = preload("res://ui/local_map.gd")
const Chapter = preload("res://ui/chapter.gd")
const Options = preload("res://ui/options.gd")
const TravelLog = preload("res://app/travel_log.gd")
const Reader = preload("res://ui/travel_reader.gd")
const READER_SCENE := preload("res://ui/scenes/TravelReader.tscn")
const InputRouter = preload("res://app/input_router.gd")
const StoryPort = preload("res://app/ports/story.gd")
const MenuPort = preload("res://app/ports/menus.gd")
const BattlePort = preload("res://app/ports/presentation.gd")

signal return_to_title

var services
var state: Dictionary
var world := World.new()
var director := Director.new()
var story := Story.new()
var battle := Battle.new()
var menus := Menus.new()
var dining := Dining.new()
var chapter := Chapter.new()
var dialogue := Dialogue.new()
var chart := Map.new()
var options := Options.new()
var hud := HUD.new()
var reader: Reader = READER_SCENE.instantiate()

var _input_router: InputRouter
var _travel_log := TravelLog.new()
var _returning_from_reader := false
var _veiled: Control
var _location: Dictionary
var _place := ""
var _description := ""
var _dialogue_part := ""
var _epilogue := Epilogue.new()
var _just_returned := false


func begin(root, campaign_state: Dictionary, resuming: bool) -> void:
	services = root
	state = campaign_state
	_input_router = InputRouter.new(self)
	_assemble()
	_wire()
	_enter_map()
	if resuming:
		if state.get("endingId", "") in Legacy.ENDINGS:
			review_chronicle()
		elif not story.resume_pending():
			services.notices.send("故地重游，前缘再续。")
	else:
		story.begin()
	_sync_mode()


func _exit_tree() -> void:
	if services:
		story.dispose()


func _assemble() -> void:
	story.setup(StoryPort.new(self))
	for layer in [world, director, hud, menus, chart, options, battle, chapter, dialogue, dining, reader]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reader.z_index = 90
	world.setup(services.art, story)
	world.movement_input = services.handset.movement
	director.setup(world, services.art, services.audio.play)
	hud.setup(services.art, world)
	var menu_port := MenuPort.new(self)
	menus.setup(menu_port)
	dining.setup(menu_port)
	battle.setup(BattlePort.new(self))
	chapter.setup(services.art)
	dialogue.setup(services.art, director)
	set_gamepad(services.using_gamepad)
	_sound_state()
	_control_state()


func _wire() -> void:
	hud.action.connect(command)
	battle.score_requested.connect(services.audio.battle)
	options.action.connect(command)
	world.area_changed.connect(_on_site_changed)
	world.interact.connect(_on_interaction)
	world.cross_threshold.connect(_through_door)
	world.status_changed.connect(hud.set_travel_status)
	world.too_far.connect(services.notices.send.bind("走近些，隔着这么远可够不着。"))
	chart.dismissed.connect(chart.hide)
	chapter.advance_season.connect(story.transition)
	chapter.close_book.connect(return_to_title.emit)
	chapter.repeat_legacy.connect(_retry_legacy)
	chapter.stay.connect(services.audio.play.bind("click"))
	chapter.record.connect(save_game.bind(false))
	chapter.play.connect(services.audio.play)
	dialogue.staging.connect(_stage)
	dialogue.visibility_changed.connect(_dialogue_visibility)
	dialogue.sound.connect(services.audio.play)
	dialogue.recalled.connect(_remember_line)
	dialogue.history_requested.connect(_read.bind(true))
	reader.closed.connect(_resume_page)
	reader.clicked.connect(services.audio.play.bind("click"))
	services.notices.posted.connect(_remember_notice)
	director.busy_changed.connect(_sync_mode)
	for view in [menus, battle, chapter, chart, options, dialogue, dining, reader]:
		view.visibility_changed.connect(_sync_mode)


func _origin() -> String:
	return "%s　·　%s" % [Seasons.current_era(state), Regions.display_name(_location, state)]


func _remember_line(speaker: String, message: String, reply: bool) -> void:
	var kind := TravelLog.Kind.REPLY if reply else TravelLog.Kind.SPEECH
	_travel_log.record(_origin(), speaker, message, kind)


func _remember_notice(message: String) -> void:
	if is_visible_in_tree() and not _location.is_empty():
		_travel_log.record(_origin(), "提示", message, TravelLog.Kind.NOTICE)


func _read(history: bool) -> void:
	if reader.visible or director.busy or dining.visible or battle.visible or chapter.visible or menus.visible or chart.visible:
		return
	if dialogue.visible and (not history or not dialogue.can_recall()):
		return
	# 演出、选项和举证现场都保留。盖住的窗口不再接鼠标滚轮、快捷键或焦点更新。
	for view in [dialogue, options]:
		if view.visible:
			view.process_mode = PROCESS_MODE_DISABLED
			view.modulate.a = 0.0
	reader.present(_travel_log, services.art, history)


func _resume_page() -> void:
	for view in [dialogue, options]:
		if view.visible:
			view.modulate.a = 1.0
			view.process_mode = PROCESS_MODE_INHERIT
	_returning_from_reader = true


func set_sheet_open(open: bool) -> void:
	if open:
		for view in [reader, dining, dialogue, chapter, options, chart, menus, hud]:
			if view.visible:
				_veiled = view
				_veiled.modulate.a = 0.0
				break
	elif is_instance_valid(_veiled):
		_veiled.modulate.a = 1.0
		_veiled = null


func set_gamepad(enabled: bool) -> void:
	for view in [hud, chart, reader, dialogue, dining, options, chapter, menus, battle]:
		view.set_gamepad(enabled)


func _dialogue_visibility() -> void:
	if not dialogue.visible:
		services.audio.dialogue({})
		if _dialogue_part == "T2_OIL_CURTAIN":
			world.stage_cue(_dialogue_part + "_END")
		_dialogue_part = ""


func _enter_map(return_from := "") -> void:
	_location = services.rules.db.MAPS[state.currentMapId]
	world.enter(_location, state, return_from)
	if state.currentSeason == "T1" and state.currentMapId == "zhuojun_inn" and not Seasons.is_scroll(state):
		state.worldFlags.FLAG_T1_ZHUO_VISITED = true
	services.audio.explore(state, _location)
	hud.update_view(state, services.rules, story.quest())


func refresh() -> void:
	# During a chapter scroll, retain the previous backdrop until the ride.
	if Seasons.is_scroll(state):
		return
	if world.district.season != state.currentSeason or _location.id != state.currentMapId:
		_enter_map()
		return
	world.refresh()
	hud.update_view(state, services.rules, story.quest())


func end_chronicle(ending_id: String) -> void:
	if state.currentSeason != "T7" or ending_id not in Legacy.ENDINGS:
		return
	state.endingId = ending_id
	state.erase("pendingStory")
	services.audio.ending(ending_id)
	_epilogue.preserve(state, services.saves)
	chapter.ending(state, _epilogue.complete, _epilogue.chronicle_saved)


func review_chronicle() -> void:
	if state.get("endingId", "") not in Legacy.ENDINGS:
		return
	_epilogue.review(state, services.saves)
	services.audio.ending(state.endingId)
	chapter.ending(state, _epilogue.complete, _epilogue.chronicle_saved)


func _retry_legacy() -> void:
	_epilogue.preserve(state, services.saves)
	chapter.legacy_result(_epilogue.complete, _epilogue.chronicle_saved)


func save_game(silent: bool = true) -> bool:
	var written: bool = services.saves.save_game(state)
	if not written:
		push_warning(services.saves.error_detail)
		services.notices.send("行程未能记下，请稍后再试。")
	elif not silent:
		services.notices.send("行程已记入本地。")
	if options.visible:
		options.record_result(written)
	if chapter.visible:
		chapter.record_result(written)
	return written


func travel(map_id: String) -> void:
	if menus.atlas.can_travel(state, map_id):
		_arrive(map_id)


## 剧情只可把玩家送往本幕的合法地图。洛阳两幕复用同一地点，须重建场景。
func chapter_travel(map_id: String) -> void:
	if not menus.atlas.current(state, map_id):
		services.notices.send("前路未通，暂且留步。")
		return
	_arrive(map_id)


func _through_door(map_id: String) -> void:
	if world.paused or not world.doors.allows(map_id, state):
		return
	var target: Dictionary = services.rules.db.MAPS.get(map_id, {})
	if target.is_empty() or not target.themes.has(state.currentSeason):
		return
	var departing: bool = _location.get("parentMap", "") == map_id
	if not departing and target.get("parentMap", "") != _location.id:
		return
	_arrive(map_id, _location.id if departing else "", true)


func _arrive(map_id: String, return_from := "", threshold := false) -> void:
	var location: Dictionary = services.rules.db.MAPS[map_id]
	var dest := Vector2i(location.spawn.x, location.spawn.y)
	if map_id == "changshan_village" and not state.worldFlags.get("FLAG_T1_ROAD_CLEAR", false):
		dest = Vector2i(6, 36)
	var point := Grid.middle(dest)
	state.currentMapId = map_id
	state.playerPos = {"x": point.x, "y": point.y, "walkFrame": 0, "animTimer": 0.0}
	if threshold:
		state.playerPos.facing = Grid.Facing.NORTH
	_enter_map(return_from)
	services.audio.play("gate_chain" if threshold else "arrayActivate")
	save_game()
	if not threshold and not state.has("pendingStory"):
		services.notices.send("已抵达【%s】" % Regions.display_name(location, state))


func control_context() -> String:
	return _input_router.context()


func on_key(event: InputEventKey) -> void:
	if director.busy:
		return
	_input_router.route(event)


func command(key: String) -> void:
	if reader.visible or director.busy or battle.visible or chapter.visible or dining.visible:
		return
	if key in ["history", "help"]:
		_read(key == "history")
		return
	if dialogue.visible:
		return
	if services.adjust_option(key):
		_sound_state()
		_control_state()
		return
	services.audio.play("click")
	match key:
		"controls":
			services.show_controls()
		"map", "casebook", "chronicle", "cultivation":
			menus.open(key)
		"local_map":
			chart.open(world, Regions.display_name(_location, state), _description)
		"save":
			save_game(false)
		"arena":
			story.arena()
		"options":
			options.show()
		"fullscreen":
			services.toggle_fullscreen()
		"title":
			if save_game():
				return_to_title.emit()


func _control_state() -> void:
	var prefs = services.preferences
	world.hero.speed = prefs.speed()
	world.camera.impact_scale = prefs.shake()
	director.set_flash_strength(prefs.flash_strength())
	battle.set_effect_intensity(prefs.shake(), prefs.flash_strength())
	dialogue.set_read_speed(prefs.read_speed())
	chapter.set_read_speed(prefs.read_speed())
	hud.set_quest_open(prefs.quest_open)
	options.set_controls(prefs)


func _sound_state() -> void:
	hud.set_sound(services.audio.muted)
	options.set_sound(services.audio.muted)


func _sync_mode() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var obscured := chapter.visible or battle.visible or dialogue.visible or director.busy
	var overlays := menus.visible or chart.visible or options.visible or dining.visible or reader.visible
	hud.visible = not obscured and not overlays
	world.visible = not battle.visible
	if world.paused and not (obscured or overlays):
		_just_returned = true
	world.paused = obscured or overlays
	if not dialogue.visible and not director.busy:
		_release_stage.call_deferred()


## 只拦刚离开面板的双击第二下。普通单击立即交还 HUD 或场景。
func block_return_click(event: InputEventMouseButton) -> bool:
	var suppress := event.double_click and (_returning_from_reader or (_just_returned and not world.paused))
	_returning_from_reader = false
	_just_returned = false
	return suppress


func _release_stage() -> void:
	if is_inside_tree() and not dialogue.visible and not director.busy:
		director.clear_stage()
		world.camera.release()


func _stage(step: Dictionary) -> void:
	if int(step.get("beat", 0)) == 0:
		_dialogue_part = step.get("scene_part", "")
		world.stage_cue(_dialogue_part)
	services.audio.dialogue(step)
	director.beat(step)
	if world.camera.directed:
		return
	if step.get("scene_id") == "T0_S01":
		world.camera.focus(Grid.at(47, 31))
	elif step.get("id") == "protagonist":
		world.camera.focus(world.hero.position)


func _on_interaction(actor: Dictionary) -> void:
	if actor.has("resident"):
		services.audio.play("click")
		var step := actor.duplicate()
		step.text = actor.line
		step.mood = actor.zone
		dialogue.open([step])
	else:
		story.interact(actor)


func _on_site_changed(place: String, note: String) -> void:
	_place = place
	_description = note
	hud.set_location(place, note)


