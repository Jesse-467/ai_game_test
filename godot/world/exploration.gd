extends RefCounted
## Only visited neighborhoods enter the journal. One bit per tile; hidden
## items are recorded independently from their underlying terrain.
const Grid = preload("res://world/grid.gd")
const Navigation = preload("res://world/navigation.gd")
const RADIUS := 6
const BYTES := (Grid.SIZE.x * Grid.SIZE.y + 7) >> 3
var revision := 0
var _data: Dictionary
var _tiles := PackedByteArray()
var _actors: Array
var _navigation: Navigation


func enter(state: Dictionary, navigation: Navigation) -> void:
	revision += 1
	_navigation = navigation
	if not state.has("exploration"):
		state.exploration = {}
	var id: String = state.currentMapId
	var districts: Dictionary = state.exploration
	if not districts.has(id):
		var bits := PackedByteArray()
		bits.resize(BYTES)
		districts[id] = {"tiles": Marshalls.raw_to_base64(bits), "actors": []}
	_data = districts[id]
	_tiles = Marshalls.base64_to_raw(_data.tiles)
	_actors = _data.actors


func seen(tile: Vector2i) -> bool:
	if not Grid.BOUNDS.has_point(tile) or _tiles.is_empty():
		return false
	var k := Grid.index(tile)
	return (_tiles[k >> 3] & (1 << (k & 7))) != 0


func found(id: String) -> bool:
	return id in _actors


func in_sight(viewer: Vector2, target: Vector2) -> bool:
	return _navigation.clear_sight(viewer, target)


func observe(point: Vector2, actors: Array[Dictionary]) -> void:
	var center := Grid.cell(point)
	var changed := false
	for dx in range(-RADIUS, RADIUS + 1):
		for dy in range(-RADIUS, RADIUS + 1):
			var tile := center + Vector2i(dx, dy)
			if dx * dx + dy * dy > RADIUS * RADIUS or not Grid.BOUNDS.has_point(tile) or seen(tile):
				continue
			if not in_sight(point, Grid.middle(tile)):
				continue
			var k := Grid.index(tile)
			_tiles[k >> 3] |= 1 << (k & 7)
			changed = true
	if changed:
		_data.tiles = Marshalls.raw_to_base64(_tiles)
	for actor in actors:
		if actor.has("portal") or not actor.manual or actor.get("hidden", false) or found(actor.id):
			continue
		var reach := 2.0 if actor.badge == "探寻" else 4.3
		if point.distance_to(actor.pos) <= reach * Grid.TILE and in_sight(point, actor.pos):
			_actors.append(actor.id)
			changed = true
	if changed:
		revision += 1
