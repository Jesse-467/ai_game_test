extends Node2D
## Same depth merge on both sides of the inn. The rear canvas sits below the
## cutaway, so nobody walking in the alley can be painted on top of a window.
const Grid = preload("res://world/grid.gd")
const Iso = preload("res://world/iso.gd")
const District = preload("res://world/district.gd")
const Traveler = preload("res://world/traveler.gd")
const Night = preload("res://world/night_watch.gd")
const Objects = preload("res://world/view/objects.gd")
const Scenery = preload("res://world/view/scenery.gd")
const Library = preload("res://art/art_library.gd")
const Life = preload("res://world/life.gd")
const Figures = preload("res://world/view/figures.gd")
const Inn = preload("res://world/view/inn.gd")
const Woodwork = preload("res://world/view/woodwork.gd")
const WHEEL := "chest_waterwheel"

var view := Rect2()
var search_area := Rect2i()
var direction_hidden := {}
var time := 0.0
var _art: Library
var _land: District
var _hero: Traveler
var _guards: Night
var _state: Dictionary
var _figures: Figures
var _actors: Array[Dictionary] = []
var _rear_actors: Array[Dictionary] = []
var _exterior: Array[District.Prop] = []
var _interior: Array[District.Prop] = []
var _cached_view := Rect2()
var _rear: Node2D
var _location: Node2D
var _roof := 0.0
var _wheel_start := -1.0
var _pictures: Dictionary
var _departures: Array[Dictionary] = []
const VISITORS := ["t0_poison_wine"]
const LEAVE_SECONDS := 1.08


func configure(land: District, hero: Traveler, art: Library, state: Dictionary,
		patrol: Night, location: Node2D) -> void:
	_land = land
	_hero = hero
	_art = art
	_state = state
	_guards = patrol
	_location = location
	_departures.clear()
	_figures = Figures.new(art, hero)
	_pictures = _figures.pictures
	_cached_view = Rect2()
	_roof = 0.0
	_wheel_start = -1.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rear = null
	if land.id == "zhuojun_inn":
		_rear = Node2D.new()
		_rear.name = "Courtyard"
		_rear.draw.connect(_draw_rear)
		location.get_node("Terrain").add_child(_rear)


func sync(points: Array[Dictionary]) -> void:
	# 人物离开时保存最后的脚点。交互与头像即时卸下，余下帧只作视觉演出。
	for id in VISITORS:
		if _pictures.has(id) and not points.any(func(p): return p.id == id):
			var here: Vector2 = _pictures[id].position
			_departures.append({"id": id, "start": time, "origin": here, "pos": here, "departure": 0.0})
	_figures.sync(points)
	if _wheel_start < 0.0 and (_state.openedChests.get(WHEEL, false) or _state.worldFlags.get("CLUE_CS_WEDGE", false)):
		_wheel_start = time


func advance(rect: Rect2, t: float, dt: float, points: Array[Dictionary], life: Life) -> void:
	view = rect.grow(125)
	if not _cached_view.encloses(view):
		_cache_scenery()
	time = t
	_figures.time = t
	_actors.clear()
	_rear_actors.clear()
	_enqueue({"id": "player", "pos": _hero.position})
	for point in points:
		if point.badge != "探寻" or _hero.position.distance_to(point.pos) < 155:
			_enqueue(point)
	for i in range(_departures.size() - 1, -1, -1):
		var visitor := _departures[i]
		var age: float = (time - visitor.start) / LEAVE_SECONDS
		if age >= 1.0:
			_departures.remove_at(i)
			continue
		visitor.departure = age
		visitor.pos = visitor.origin + Vector2(0, Grid.TILE * smoothstep(0.02, 1.0, age))
		_enqueue(visitor)
	for person in life.town.people:
		if not (_guards.active and Night.RIDGE.has_point(Grid.cell(person.pos))):
			_enqueue(person)
	for animal in life.wildlife.animals:
		_enqueue(animal)
	for guard in _guards.visible_guards:
		_enqueue({"id": "patrol", "pos": guard.pos, "guard": guard})
	_actors.sort_custom(_nearer)
	if _rear:
		_rear_actors.sort_custom(_nearer)
		_rear.queue_redraw()
		var behind := Inn.behind(_hero.position)
		var near := Inn.ROOM.grow(72.0).has_point(_hero.position)
		var outside := not behind and not near and not Inn.ROOF_RECT.has_point(Iso.project(_hero.position))
		_roof = move_toward(_roof, 1.0 if outside else 0.0, dt * 4.6)
		var shell := _location.self_modulate
		shell.a = move_toward(shell.a, 0.27 if behind else 1.0, dt * 6.0)
		_location.self_modulate = shell
	queue_redraw()


static func _nearer(a: Dictionary, b: Dictionary) -> bool:
	return a.depth < b.depth


func _cache_scenery() -> void:
	# 仅在镜头越过预留边缘时重新筛选，道具保持原有排序。
	_cached_view = view.grow(150.0)
	_exterior.clear()
	_interior.clear()
	for item in _land.objects:
		if not _cached_view.intersects(item.bounds):
			continue
		if item.behind_room:
			_exterior.append(item)
		else:
			_interior.append(item)


func _enqueue(actor: Dictionary) -> void:
	if direction_hidden.has(actor.id):
		return
	var spot := Iso.project(actor.pos)
	if not view.has_point(spot):
		return
	var entry := {"actor": actor, "depth": spot.y, "spot": spot}
	if _rear and Inn.behind(actor.pos):
		_rear_actors.append(entry)
	else:
		_actors.append(entry)


func _draw_rear() -> void:
	if is_instance_valid(_rear):
		_merge(_rear, _rear_actors, true)


func _draw() -> void:
	if not _land:
		return
	if search_area.has_area():
		Woodwork.cordon(self, Grid.bounds(search_area), view, time)
	_tracks()
	for guard in _guards.visible_guards:
		if guard.light.size() > 2:
			var cone: PackedVector2Array = Iso.BASIS * guard.light
			draw_colored_polygon(cone, Color("ffcc386e"))
			draw_polyline(cone, Color("ffea9acb"), 1.8)
	_merge(self, _actors, false)
	if _rear and _roof > 0.001 and Inn.ROOF_RECT.intersects(view):
		var key := "iso_halls_winter" if _land.winter else "iso_halls"
		draw_texture_rect(_art.sheets.tile(key, 2), Inn.ROOF_RECT, false, Color(1, 1, 1, _roof))


func _merge(canvas: Node2D, actors: Array[Dictionary], rear: bool) -> void:
	var index := 0
	var observer := Iso.project(_hero.position)
	var turning := _wheel_start >= 0.0
	var scenery := _exterior if rear else _interior
	for item in scenery:
		if not view.intersects(item.bounds):
			continue
		while index < actors.size() and actors[index].depth <= item.depth:
			_figures.draw(canvas, actors[index])
			index += 1
		Scenery.render(canvas, item, _art, observer, time - _wheel_start if turning else time, turning)
	while index < actors.size():
		_figures.draw(canvas, actors[index])
		index += 1


func _tracks() -> void:
	var links := {
		"t0_hoof": [36, 32], "t0_horse_thief": [34, 24], "t0_ash": [52, 36],
		"t0_black_arrow": [62, 37], "t1_footprint": [50, 33], "t1_thread": [55, 40],
		"t1_wheat": [65, 49], "t1_seed_thief": [72, 56], "t1_rag": [31, 57],
		"t1_smoke": [24, 60], "t1_atie": [14, 62]
	}
	for id in links:
		if not _pictures.has(id):
			continue
		var start: Array = links[id]
		var a := Grid.at(start[0], start[1])
		var b: Vector2 = _pictures[id].position
		var n := ceili(a.distance_to(b) / 18.0)
		for i in range(1, n):
			var pt := Iso.project(a.lerp(b, i / float(n))) + Vector2(4 if i % 2 else -4, 0)
			if not view.has_point(pt):
				continue
			var flicker := 0.5 + 0.42 * cos(4.0 * time - i * 0.55)
			draw_rect(Rect2(pt.round(), Vector2(6, 8)), Color("462b1aac"))
			draw_rect(Rect2(pt.round(), Vector2(6, 3)), Color(1.0, 0.9, 0.5, flicker))
	if _pictures.has("t1_shadow") and _state.worldFlags.get("FLAG_T1_FOREST_TRAIL", false):
		for i in range(1, 11):
			var pt := Iso.tile(61.5 + i * 0.5, 56.5)
			Objects.spark(self, pt, time + i * 0.29)
