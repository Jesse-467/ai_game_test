extends Control
## 随身舆图和小图共用同一局部视窗。只采样脚下附近已见的格子。
## 图上选中的是手记条目，不能设定目的地、移动人物或与地图对象交互。

const Grid = preload("res://world/grid.gd")
const District = preload("res://world/district.gd")
const Ink = preload("res://ui/ink.gd")
const Speech = preload("res://ui/speech.gd")
const Mark = preload("res://ui/atlas_mark.gd")
const TERRAIN = preload("res://art/terrain.png")
const RADIUS := 8
## 正北为上，周围未发现的地格保持留白。
const WINDOW_WIDTH := float(Grid.TILE * (2 * RADIUS + 4))
## 宽屏多出的留白交给地名与暗纹，保持图心南北两侧的可读范围。
const ATLAS_ASPECT_LIMIT := 1.20
const MIN_TARGET := Vector2(44.0, 44.0)
const GROUND := Color("14272b")
const FOG := Color("274042")
const PLAYER := Color("76ffd3")
const FRAME := Color("d4ba80")
const PIN_STEPS := [
	Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
	Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)
]
const TINT := [
	Color("bbd7b4"), Color("b9cce6"), Color("e8cab7"), Color("ffe0b0"), Color("deddd1"),
	Color("aee6e3"), Color("f6dfbd"), Color("c5d497"), Color("f6dda9")
]

## 保留 HUD 的开卷信号，参数只传当前脚下位置。
signal chosen(point: Vector2)
signal inspected(id: String)
signal browsed(step: int)

var large := false
var _map: District
var _world
var _font: Font
var _selected := ""
var _hits: Array[Dictionary] = []
var _reserved: Array[Rect2] = []
var _paper := Paper.new()
var _candidates: Array[Dictionary] = []
var _entries: Array[Dictionary] = []
var _region_cell := Vector2i(-1, -1)
var _last_position := Vector2.INF
var _revision := -1
var _facing := Grid.Facing.SOUTH
var _factor := 0.0
var _offset := Vector2.ZERO
var _view := PackedVector2Array()
var _last_footprint := PackedVector2Array()


func configure(world, expanded: bool) -> void:
	if _map != world.district or large != expanded:
		_revision = -1
	_world = world
	_map = world.district
	large = expanded
	_selected = ""
	_hits.clear()
	_font = get_theme_default_font()
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_ARROW if large else CURSOR_POINTING_HAND
	texture_filter = TEXTURE_FILTER_LINEAR
	clip_contents = true
	# 同格的剧情对象会随取证、交付而消失，门栅和桥面也可能同时改变。
	_update_window(true)


func _process(_delta: float) -> void:
	if _map and is_visible_in_tree():
		_update_window(false)


func _update_window(refresh_points: bool) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		_revision = -1
		return
	var here: Vector2 = _world.hero.position
	var cell := Grid.cell(here)
	var revision: int = _world.exploration.revision
	var width := minf(size.x, size.y * ATLAS_ASPECT_LIMIT) if large else size.x
	var factor := width / WINDOW_WIDTH
	var rebuild := refresh_points or cell != _region_cell or revision != _revision or _factor != factor
	if rebuild:
		_factor = factor
		_region_cell = cell
		_revision = revision
		_paper.rebuild(_map, _world.exploration, cell, factor, large)
		_collect()
	var offset := size * 0.5 - here * factor
	# 小图整张底图一起移过一个像素，不逐格取整，避免相邻格子开缝和材质游动。
	if not large:
		offset = offset.round()
	var facing: int = _world.hero.facing
	var repaint := rebuild or _offset != offset
	_offset = offset
	if repaint or here != _last_position:
		_last_position = here
		repaint = _check_sight(here) or repaint
	var corners: PackedVector2Array = _world.camera.view_footprint()
	if repaint or _last_footprint != corners:
		_last_footprint = corners
		var frame := PackedVector2Array()
		for corner in corners:
			frame.append(_project(corner).round())
		if frame != _view:
			_view = frame
			queue_redraw()
	if not repaint and _facing == facing:
		return
	if repaint:
		# 下一次绘制只给真正排进图面的标记建热区。窗口缩放间隙不沿用旧位置。
		_hits.clear()
	_facing = facing
	queue_redraw()


func _project(point: Vector2) -> Vector2:
	return _offset + point * _factor


## 仅走动时复核近处已识别对象的遮挡。镜头平移、缩放都不能替人物发现新线索。
func _check_sight(here: Vector2) -> bool:
	var frame := Rect2(Vector2.ZERO, size).grow(-8.0 if large else -3.0)
	var changed := false
	for entry in _candidates:
		var listed := frame.has_point(_project(entry.pos)) and bool(_world.exploration.in_sight(here, entry.pos))
		if listed != entry.get("listed", false):
			changed = true
			entry.listed = listed
	if changed:
		_entries.clear()
		for entry in _candidates:
			if entry.get("listed", false):
				_entries.append(entry)
	return changed


## 同一过滤口径同时约束图钉、右侧见闻册和鼠标选择。剧情已移除的点不会再现。
func records() -> Array[Dictionary]:
	return _entries


func _collect() -> void:
	_entries.clear()
	_candidates.clear()
	for i in _map.marks.size():
		var place := _map.marks[i]
		if _paper.contains(place.cell):
			_candidates.append({
				"key": "place_" + str(i), "pos": Grid.middle(place.cell), "landmark": true,
				"name": place.name, "info": place.text, "type": "地标", "color": Ink.GOLD
			})
	for actor in _world.actions.points:
		# 旧档也可能记录过伏击点。剧情改为自动触发后，不能凭旧记录显示它。
		if actor.get("hidden", false) or not actor.get("manual", false) or not _world.exploration.found(actor.id):
			continue
		if not _paper.contains(Grid.cell(actor.pos)):
			continue
		var badge: String = actor.get("badge", "")
		if badge in ["", "主线", "伏笔", "奇遇", "招募", "知己"]:
			badge = "物件" if actor.get("isProp", false) or actor.get("isSign", false) else "相识"
		_candidates.append({
			"key": actor.id, "pos": actor.pos, "landmark": false,
			"name": actor.name, "info": actor.get("title", ""),
			"type": badge, "color": Ink.BLUE
		})


func select_entry(id: String) -> void:
	for entry in records():
		if entry.key == id:
			_selected = id
			queue_redraw()
			inspected.emit(id)
			return


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) if large else point.distance_to(size * 0.5) <= size.x * 0.5


func _gui_input(event: InputEvent) -> void:
	if not _map:
		return
	if large and event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_ARROW if _entry_at(event.position).is_empty() else CURSOR_POINTING_HAND
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		if large and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			browsed.emit(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if not large:
			chosen.emit(_world.hero.position)
			return
		var id := _entry_at(event.position)
		if not id.is_empty():
			select_entry(id)


func _get_tooltip(at_position: Vector2) -> String:
	if not large:
		return tooltip_text
	var id := _entry_at(at_position)
	if not id.is_empty():
		for entry in records():
			if entry.key == id:
				return "%s　·　%s" % [entry.type, entry.name]
	return ""


func _entry_at(point: Vector2) -> String:
	# 先按绘制的前后次序命中实际图记。有重合的扩展热区时，选最近的已画边界。
	var nearest := ""
	var distance := INF
	for index in range(_hits.size() - 1, -1, -1):
		var hit: Dictionary = _hits[index]
		var rect: Rect2 = hit.rect
		if rect.has_point(point):
			return hit.key
		var extent := rect.size.max(MIN_TARGET)
		if not Rect2(rect.get_center() - extent * 0.5, extent).has_point(point):
			continue
		var gap := point.distance_squared_to(point.clamp(rect.position, rect.end))
		if gap < distance:
			nearest = hit.key
			distance = gap
	return nearest


func _draw() -> void:
	if not _map:
		return
	_hits.clear()
	_reserved.clear()
	_draw_paper()
	draw_set_transform(_offset)
	if _paper.mesh.get_surface_count() > 0:
		draw_mesh(_paper.mesh, TERRAIN)
	if not _paper.edges.is_empty():
		draw_multiline(_paper.edges, Color(Ink.BG, 0.8), 2.0)
	if not _paper.banks.is_empty():
		draw_multiline(_paper.banks, Color("a3d4da9c"), 1.5)
	draw_set_transform(Vector2.ZERO)
	_camera_frame()
	if large:
		_compass()
	var entries := records()
	var here := size * 0.5
	_reserved.append(Rect2(here - Vector2(18, 18), Vector2(36, 36)))
	for entry in entries:
		_mark(entry)
	if large:
		_caption_entries(entries)
	_draw_player(here)


func _draw_paper() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(GROUND, 0.67 if large else 0.45))
	if not large:
		return
	# 无地形信息的暗纹铺在未记区域。没有全区贴图或全图缩放路径。
	for x in range(0, ceili(size.x + size.y * 2) + 36, 36):
		draw_line(Vector2(x, 0), Vector2(x - size.y * 2, size.y), Color(FOG, 0.36), 1.0)
		draw_line(Vector2(size.x - x, 0), Vector2(size.x - x + size.y * 2, size.y), Color(FOG, 0.36), 1.0)


## 不把边框挤回图面。平移过远时仅保留镜头与本幅舆图相交的那部分。
func _camera_frame() -> void:
	if _view.size() != 4:
		return
	var frame := _view.duplicate()
	frame.append(frame[0])
	draw_polyline(frame, Color(Ink.DEEP, 0.52), 3.0)
	draw_polyline(frame, Color(FRAME, 0.68), 1.0)
	var arm := 16.0 if large else 7.0
	for i in 4:
		for next in [(i + 1) % 4, (i + 3) % 4]:
			draw_line(frame[i], frame[i].move_toward(frame[next], arm), FRAME, 2.0)


## 图面始终正北朝上，光点单独表示人物面向。
func _compass() -> void:
	var center := Vector2(57, size.y - 54.0)
	_reserved.append(Rect2(center - Vector2(48, 48), Vector2(96, 96)))
	draw_circle(center, 42, Color(Ink.DEEP, 0.92))
	draw_arc(center, 41, 0.0, TAU, 48, Ink.LINE, 1.5)
	draw_circle(center, 2, Ink.LINE)
	var axes := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	var names := ["北", "东", "南", "西"]
	for index in 4:
		var direction: Vector2 = axes[index]
		var color := Ink.GOLD if index == 0 else Ink.MUTED
		draw_line(center + direction * 6.0, center + direction * 17.0, color, 1.5)
		var at := (center + direction * 29.0 + Vector2(-9, 6)).round()
		draw_string(_font, at, names[index], HORIZONTAL_ALIGNMENT_CENTER, 18, 16, color)


func _mark(entry: Dictionary) -> void:
	var center := _project(entry.pos).round()
	var radius := 7.0 if large else 2.25
	if large:
		entry.erase("pin")
		var pin := _free_pin(center)
		if pin == Vector2.INF:
			return
		entry.pin = pin
		if pin != center:
			draw_line(center, pin, Color(entry.color, 0.7), 1.5)
		center = pin
	if entry.key == _selected:
		draw_arc(center, radius + 5, 0, TAU, 32, Ink.DEEP, 5.0, true)
		draw_arc(center, radius + 5, 0, TAU, 32, Ink.TEXT, 2.0, true)
	Mark.paint(self, center, entry.landmark, radius)
	if large:
		var hit := Rect2(center - Vector2(11, 11), Vector2(22, 22))
		_hits.append({"rect": hit, "key": entry.key})
		_reserved.append(hit)


func _free_pin(at: Vector2) -> Vector2:
	var bounds := Rect2(Vector2.ZERO, size).grow(-4)
	for delta: Vector2 in PIN_STEPS:
		var candidate := at + delta * 36.0
		var hit := Rect2(candidate - Vector2(11, 11), Vector2(22, 22))
		if bounds.encloses(hit) and _free(hit):
			return candidate
	return Vector2.INF


func _caption_entries(entries: Array[Dictionary]) -> void:
	# 优先给当前手记和地标排字，其余条目按剩余空间放置。右册始终可查阅全部本地见闻。
	for tier in 3:
		for entry in entries:
			var priority: int = 0 if entry.key == _selected else (1 if entry.landmark else 2)
			if priority == tier and entry.has("pin"):
				_caption(entry)


func _caption(entry: Dictionary) -> void:
	var pin: Vector2 = entry.pin
	var width := ceilf(_font.get_string_size(entry.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) + 18.0
	var extent := Vector2(width, 28)
	var allowed := Rect2(Vector2.ZERO, size).grow(-6)
	for offset: Vector2 in [Vector2(-width / 2, -48), Vector2(-width / 2, 20),
			Vector2(21, -14), Vector2(-width - 21, -14)]:
		var box := Rect2((pin + offset).round(), extent)
		if not allowed.encloses(box) or not _free(box):
			continue
		var tint: Color = Ink.GOLD if entry.key == _selected else entry.color
		Speech.letter(self, _font, entry.name, box, 16, tint)
		_hits.append({"rect": box, "key": entry.key})
		_reserved.append(box)
		break


func _free(box: Rect2) -> bool:
	for occupied in _reserved:
		if box.grow(3).intersects(occupied):
			return false
	return true


func _draw_player(center: Vector2) -> void:
	var radius := 13.0 if large else 7.0
	var inset := 2.5 if large else 1.5
	var spot := 3.0 if large else 1.7
	var direction: Vector2 = Grid.BEARINGS[_facing]
	draw_circle(center, radius + 1.5, Ink.DEEP)
	draw_circle(center, radius, PLAYER)
	draw_circle(center, radius - inset, Ink.DEEP)
	draw_circle(center + direction * (radius - inset - spot - 0.75), spot, Color.WHITE)


## 已探明的局部地形合为一张图。每格四个顶点共用一份 UV 采样和顶点色。
## 只保存本次要画的地格，取景框、图记选中与原地转身都无需重新生成地面。
class Paper:
	const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	const CORNERS := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
	var mesh := ArrayMesh.new()
	var edges := PackedVector2Array()
	var banks := PackedVector2Array()
	var _visible_cells: Dictionary = {}
	var _uv: Dictionary = {}
	var _vertices := PackedVector2Array()
	var _colors := PackedColorArray()
	var _texture_points := PackedVector2Array()
	var _indices := PackedInt32Array()


	func contains(tile: Vector2i) -> bool:
		return _visible_cells.has(tile)


	func rebuild(district: District, exploration, cell: Vector2i, factor: float, detail: bool) -> void:
		mesh.clear_surfaces()
		edges.clear()
		banks.clear()
		_visible_cells.clear()
		_vertices.clear()
		_colors.clear()
		_texture_points.clear()
		_indices.clear()
		var area := Rect2i(cell - Vector2i.ONE * RADIUS, Vector2i.ONE * (2 * RADIUS + 1))
		area = area.intersection(Grid.BOUNDS)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var tile := Vector2i(x, y)
				# 以脚下格最远角为准，格内平移时仍不超出八格。
				var span := Vector2((tile - cell).abs()) + Vector2(0.5, 0.5)
				if span.length_squared() > RADIUS * RADIUS or not exploration.seen(tile):
					continue
				_add_tile(district, tile, factor, span.length() / RADIUS)
		if _vertices.is_empty():
			return
		if detail:
			_outline(district, factor)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vertices
		arrays[Mesh.ARRAY_TEX_UV] = _texture_points
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_INDEX] = _indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


	func _add_tile(district: District, tile: Vector2i, factor: float, distance: float) -> void:
		var kind := district.surface(tile)
		var solid := district.blocked[Grid.index(tile)] != 0 and kind != District.Surface.WATER
		_visible_cells[tile] = not solid and kind != District.Surface.WATER
		var tint: Color = TINT[kind]
		if solid:
			tint = tint.darkened(0.59)
		tint.a = 0.91 - 0.79 * smoothstep(0.61, 1.0, distance)
		var n := _vertices.size()
		for corner: Vector2i in CORNERS:
			_vertices.append(Vector2(tile + corner) * Grid.TILE * factor)
		_texture_points.append_array(_texture_uv(tile, kind))
		for i in 4:
			_colors.append(tint)
		for i in [0, 1, 2, 0, 2, 3]:
			_indices.append(n + i)


	## 仅画已见地块之间的岸线与墙边。门洞、桥头的缺口沿用脚下地形，未探区域不补线。
	func _outline(district: District, factor: float) -> void:
		for tile: Vector2i in _visible_cells:
			if _visible_cells[tile]:
				continue
			var water := district.surface(tile) == District.Surface.WATER
			for i in 4:
				if not _visible_cells.get(tile + SIDES[i], false):
					continue
				var a := Vector2(tile + CORNERS[i]) * Grid.TILE * factor
				var b := Vector2(tile + CORNERS[(i + 1) % 4]) * Grid.TILE * factor
				if water:
					banks.append(a)
					banks.append(b)
				else:
					edges.append(a)
					edges.append(b)


	## 地形图集每块 418 像素，跳过外圈 4 像素后按 5×5 采样，防止邻接材质渗色。
	func _texture_uv(tile: Vector2i, kind: int) -> PackedVector2Array:
		var key := Vector3i(tile.x % 5, tile.y % 5, kind)
		if _uv.has(key):
			return _uv[key]
		var base := Vector2(kind % 3, floori(kind / 3.0)) * 418.0 + Vector2(4, 4)
		var top: Vector2 = (base + Vector2(key.x, key.y) * 82.0) / TERRAIN.get_size()
		var step: Vector2 = Vector2(82, 82) / TERRAIN.get_size()
		_uv[key] = PackedVector2Array([top, top + Vector2(step.x, 0), top + step, top + Vector2(0, step.y)])
		return _uv[key]
