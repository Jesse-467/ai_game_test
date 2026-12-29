extends Control
## 三维场景上方的姓名、短话与门牌。绘制层本身不接收输入，只有可交互文字的实际字区参与命中。
const Inn = preload("res://world/regions/inn_plan.gd")
const Ink = preload("res://ui/ink.gd")
const Grid = preload("res://world/grid.gd")
const Rig = preload("res://world/view3d/camera_rig3d.gd")
const Motion = preload("res://art/animation_library.gd")
const Interactions = preload("res://world/interaction.gd")
const Night = preload("res://world/night_watch.gd")
const Speech = preload("res://ui/speech.gd")
const Objects = preload("res://world/view/objects.gd")
const Layout = preload("res://world/view/label_layout.gd")
const NAME := Color("fff7e7")
const TITLE := Color("ffe0a3")
const FOCUS := Color("aeffdf")
const HOVER := Color("fff0af")
const UNDERPRINT := Color("12131bd9")
const DIALOGUE_SIZE := 17
const NAME_SIZE := 21
const TITLE_SIZE := 17
const TAG_SIZE := 18
const DOOR_HEIGHT := Motion.HERO_METRES * 1.20
const ORDINARY := 3
const CHATTER := 4

var _rig: Rig
var _points: Interactions
var _land
var _crowd
var _hero
var _watch: Night
var _sight: Callable
var _hits := {}
var _speech := ""
var _speaker := ""
var _remaining := 0.0
var _type: Font
var hud_parts: Array[Control] = []
var _paper := Speech.paper()
var _thought := Speech.paper(true)
var _layout := Layout.new()
var _marks: Array[Dictionary] = []
var _widths: Dictionary = {}
var _passages: Dictionary = {}
var _line := 0.0
var _name_height := 0.0
var _title_height := 0.0
var _dirty := true
var _camera_pose := Transform3D.IDENTITY
var _lens := Projection()
var _hero_at := Vector2.INF
var _near := ""
var _multiple := false
var _over := ""
var _observed := Rect2()
var _feet := PackedVector2Array()
var _quotes := PackedStringArray()


func _ready() -> void:
	resized.connect(_invalidate_hits)
	visibility_changed.connect(_invalidate_hits)


func _invalidate_hits() -> void:
	_hits.clear()
	_dirty = true


func _hud_changed() -> void:
	_dirty = true


## 地图开关、人物出入和交互文案由世界层统一刷新。下一次投影只读更新后的地面与人物。
func invalidate() -> void:
	_invalidate_hits()
	if is_visible_in_tree():
		queue_redraw()


func configure(rig: Rig, hero, land, points: Interactions, crowd, watch: Night,
		sight: Callable = Callable()) -> void:
	if _land != land:
		_hits.clear()
		_speech = ""
		_speaker = ""
		_remaining = 0.0
	_rig = rig
	_hero = hero
	_land = land
	_points = points
	_crowd = crowd
	_watch = watch
	_sight = sight
	_type = get_theme_default_font()
	_line = ceilf(_type.get_height(DIALOGUE_SIZE))
	_name_height = ceilf(_type.get_height(NAME_SIZE)) + 2.0
	_title_height = ceilf(_type.get_height(TITLE_SIZE)) + 2.0
	_widths.clear()
	_passages.clear()
	_marks.clear()
	_feet.clear()
	_quotes.clear()
	for part in hud_parts:
		if not is_instance_valid(part) or part.item_rect_changed.is_connected(_hud_changed):
			continue
		part.item_rect_changed.connect(_hud_changed)
		part.visibility_changed.connect(_hud_changed)
	_dirty = true
	mouse_filter = MOUSE_FILTER_IGNORE


func say(text: String) -> void:
	_speech = text
	_speaker = _source(text)
	_remaining = clampf(text.length() * 0.105, 3.0, 6.0)
	_dirty = true
	if is_visible_in_tree():
		queue_redraw()


## 一句话只认一次说话人。移开鼠标、路人走近都不能把已经说出的话转到旁人头上。
func _source(text: String) -> String:
	var name := text.get_slice("　", 0).strip_edges() if text.contains("　") else ""
	if name.is_empty() or name == "林昭":
		return "player"
	if _points:
		for person in [_points.nearest, _points.hovered]:
			if person.get("name", "") == name and person.get("manual", true) and not person.get("hidden", false):
				return person.id
	return ""


func advance(delta: float) -> void:
	if not is_visible_in_tree() or not _rig:
		return
	if _remaining > 0.0:
		_remaining = maxf(0.0, _remaining - delta)
		if _remaining <= 0.0:
			_speech = ""
			_speaker = ""
			_dirty = true
	if _dirty or _projection_changed() or _residents_changed():
		queue_redraw()


## 记住上次真正落笔的镜头，包含震屏偏移、镜头阻尼与画幅变化。
func _projection_changed() -> bool:
	return _hero.position != _hero_at or _points.nearest.get("id", "") != _near \
			or (_points.candidate_count > 1) != _multiple \
			or _points.hovered.get("id", "") != _over \
			or _rig.get_camera_transform() != _camera_pose or _rig.get_camera_projection() != _lens


func _residents_changed() -> bool:
	if _feet.size() != _crowd.people.size():
		return true
	for i in _feet.size():
		var person: Dictionary = _crowd.people[i]
		var foot: Vector2 = person.pos
		if foot == _feet[i] and person.speech == _quotes[i]:
			continue
		# 离开画面的最后一步也要重画，以便收起已经消失的人名与气泡。
		if _observed.has_point(foot) or _observed.has_point(_feet[i]):
			return true
	return false


func hit(at: Vector2) -> Dictionary:
	if not is_visible_in_tree():
		return {}
	for key in _hits:
		if not key.has_point(at):
			continue
		var actor: Dictionary = _hits[key]
		if actor.has("resident"):
			if _watch.restricted(actor.pos) or _is_obscured(actor.pos):
				return {}
		else:
			# 重绘之前剧情可能已经撤掉此人，或把同名站点改成自动触发。
			var current := _points.find(actor.id)
			if current.is_empty() or not current.manual or current.get("hidden", false) or current.pos != actor.pos:
				return {}
			if current.has("portal") and not current.leaving and not _at_door(current):
				return {}
			actor = current
		return actor
	return {}


func to_local_point(point: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * point


func _draw() -> void:
	if not _rig or size.x <= _line or size.y <= _line:
		return
	_dirty = false
	_camera_pose = _rig.get_camera_transform()
	_lens = _rig.get_camera_projection()
	_hero_at = _hero.position
	_near = _points.nearest.get("id", "")
	_multiple = _points.candidate_count > 1
	_over = _points.hovered.get("id", "")
	_hits.clear()
	_marks.clear()
	_layout.begin(self, hud_parts, _line)
	var hero_head := _rig.project(_hero.position, Motion.HERO_METRES)
	_layout.protect(hero_head, _rig.project(_hero.position))
	_collect()
	_marks.sort_custom(_first)
	if _remaining > 0.0 and not _speech.is_empty():
		_notice(hero_head)
	for mark in _marks:
		if mark.priority == CHATTER:
			continue
		var actor: Dictionary = mark.actor
		var hue := _tone(mark.priority)
		if mark.human:
			_name(actor, mark, hue)
		else:
			_tag(actor.name, mark.head, hue, actor)
	_signs()
	for mark in _marks:
		var speech: String = mark.actor.get("speech", "")
		if not speech.is_empty():
			_bubble(mark.head, speech, false, true)


## 只查当前镜头内的正当目标。地物及门槛保留原有可交互边缘，不用道具内部的阻挡格裁掉门牌。
func _collect() -> void:
	var area := _rig.area().grow(Grid.TILE * 3.0)
	_observed = area
	for actor in _points.points:
		if not actor.manual or actor.get("hidden", false) or not area.has_point(actor.pos):
			continue
		if actor.has("portal"):
			if not actor.leaving:
				continue
			_door(actor.pos, actor.half_span)
		var reach := 72.0 if actor.badge == "探寻" else 153.0
		if actor.pos.distance_squared_to(_hero.position) > reach * reach:
			continue
		_collect_one(actor, false)
	if _feet.size() != _crowd.people.size():
		_feet.resize(_crowd.people.size())
		_quotes.resize(_crowd.people.size())
	for i in _feet.size():
		var person: Dictionary = _crowd.people[i]
		_feet[i] = person.pos
		_quotes[i] = person.speech
		if area.has_point(person.pos) and not _watch.restricted(person.pos):
			_collect_one(person, true)
	for hall in _land.halls:
		var gate: Rect2i = hall.entrance()
		var entrance := Grid.bounds(gate)
		if area.intersects(entrance):
			_door(entrance.get_center(), Vector2(gate.size) * 0.5)
	for sign in _land.signs:
		if sign.door != Vector2.ZERO and area.has_point(sign.door):
			_door(sign.door, Vector2(0.85, 0.46), DOOR_HEIGHT, not sign.destination.is_empty())
	if _land.id == "zhuojun_inn":
		for gate: Rect2i in [Inn.FRONT, Inn.SIDE]:
			var door := Grid.bounds(gate)
			if area.intersects(door):
				_door(door.get_center(), Vector2(gate.size) * 0.5, Inn.DOOR_HEIGHT)


func _door(center: Vector2, half: Vector2, height := DOOR_HEIGHT, walkable := true) -> void:
	# 正门、西侧门、三格院门的宽深不同。取八角投影，防止偏离镜头中心时漏掉门框一侧。
	var projected := Rect2(_rig.project(center), Vector2.ZERO)
	for corner in [Vector2.ONE, -Vector2.ONE, Vector2(1, -1), Vector2(-1, 1)]:
		var at: Vector2 = center + corner * half * Grid.TILE
		projected = projected.expand(_rig.project(at))
		projected = projected.expand(_rig.project(at, height))
	if walkable:
		_layout.entrance(projected)
	else:
		# 帅帐等仅有建筑题签，受访人就在门前。避让气泡，仍给本人保留名签。
		_layout.prefer_clear(projected)


func _collect_one(actor: Dictionary, resident: bool) -> void:
	if _is_obscured(actor.pos):
		return
	var portal := actor.has("portal")
	var human := resident or (not portal and Objects.human(actor))
	# 人物图框已含帽顶余量。姓名与图框之间只留排版层按字高算出的间距，近镜头不再多抬一截。
	var height := DOOR_HEIGHT + 0.44 if portal else Objects.height(actor)
	var prop := not human and not portal
	if prop:
		height += 0.26
	var head := _rig.project(actor.pos, height)
	if prop and actor.id in _land.scene_props:
		head = _points.prop_caption(actor, head)
	if not _layout.frame.has_point(head):
		return
	var priority := _priority(actor, resident)
	if _sight.is_valid() and not _sight.call(_hero.position, actor.pos):
		return
	if human:
		_layout.protect(head, _rig.project(actor.pos))
	if priority == CHATTER and actor.speech.is_empty():
		return
	_marks.append({"actor": actor, "priority": priority, "head": head, "human": human,
		"distance": _hero.position.distance_squared_to(actor.pos)})


func _priority(actor: Dictionary, resident: bool) -> int:
	if _points.nearest.get("id", "") == actor.id:
		return 0
	# 从立像挪到名签时继续高亮。只接收宿主送入 hit 的位置，不主动轮询录图窗口的指针。
	if _points.hovered.get("id", "") == actor.id or (_remaining > 0.0 and _speaker == actor.id):
		return 1
	if actor.get("objective", false) or actor.has("portal"):
		return 2
	return CHATTER if resident else ORDINARY


static func _tone(priority: int) -> Color:
	match priority:
		0: return FOCUS
		1: return HOVER
		2: return Ink.GOLD
		_: return NAME


static func _first(left: Dictionary, right: Dictionary) -> bool:
	if left.priority != right.priority:
		return left.priority < right.priority
	if left.distance != right.distance:
		return left.distance < right.distance
	return left.actor.id < right.actor.id


func _name_extent(actor: Dictionary) -> Vector2:
	var title: String = actor.get("title", "")
	var who: String = actor.name
	var width := _measure(who, NAME_SIZE) + _accent_width(actor)
	var height := _name_height
	if not title.is_empty() and title != who:
		width = maxf(width, _measure(title, TITLE_SIZE))
		height += _title_height
	return Vector2(width + 8.0, height)


func _name(actor: Dictionary, mark: Dictionary, hue: Color) -> void:
	var extent := _name_extent(actor)
	var with_title := extent.y > _name_height
	var selected: bool = mark.priority == 0
	var rect := _layout.above(mark.head, extent, selected)
	if not rect.has_area() and with_title:
		with_title = false
		var compact := Vector2(_measure(actor.name, NAME_SIZE) + _accent_width(actor) + 8.0, _name_height)
		rect = _layout.above(mark.head, compact, selected)
	if not rect.has_area():
		return
	if with_title:
		_letter(actor.title, Rect2(rect.position, Vector2(rect.size.x, _title_height)), TITLE_SIZE, TITLE)
	var line := Rect2(rect.position.x, rect.end.y - _name_height, rect.size.x, _name_height)
	_letter(actor.name, line, NAME_SIZE, hue)
	if selected and _multiple:
		_accent(line)
	_hits[rect] = actor
	# 说话时靠着本人的名签上沿起笔，不使用固定两行的假设。
	mark.head = Vector2(mark.head.x, rect.position.y)


## 雪面、火光与窗纸上先落一道深墨字影，再用共用字形描边。只画字，不铺底板。
func _letter(value: String, line: Rect2, pixels: int, color: Color) -> void:
	var ascent := _type.get_ascent(pixels)
	var leading := (line.size.y - _type.get_height(pixels)) * 0.5
	var baseline := line.position + Vector2(0.0, leading + ascent + 1.0)
	draw_string_outline(_type, baseline, value, HORIZONTAL_ALIGNMENT_CENTER,
		line.size.x, pixels, 5, UNDERPRINT)
	Speech.letter(self, _type, value, line, pixels, color)


## 多项同席时以成对的玉菱标示按键目标。鼠标悬停只改字色，两者不混用。
func _accent_width(actor: Dictionary) -> float:
	if not _multiple or actor.is_empty() or actor.id != _near:
		return 0.0
	return _line


func _accent(line: Rect2) -> void:
	var half := floorf(_line * 0.17)
	for side: float in [-1.0, 1.0]:
		var center := (line.get_center() + Vector2.RIGHT * side * (line.size.x * 0.5 - half - 2.0)).round()
		var points := PackedVector2Array([
			center + Vector2.UP * half, center + Vector2.RIGHT * half,
			center + Vector2.DOWN * half, center + Vector2.LEFT * half, center + Vector2.UP * half
		])
		draw_polyline(points, UNDERPRINT, 4.0, true)
		draw_polyline(points, FOCUS, 1.75, true)


func _measure(value: String, px: int) -> float:
	if not _widths.has(px):
		_widths[px] = {}
	var cache: Dictionary = _widths[px]
	if not cache.has(value):
		cache[value] = ceilf(_type.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return cache[value]


func _tag(value: String, foot: Vector2, color: Color, actor: Dictionary = {}) -> void:
	var selected: bool = not actor.is_empty() and actor.id == _near
	var rect := _layout.above(foot, _tag_extent(value, actor), selected)
	if not rect.has_area():
		return
	_letter(value, rect, TAG_SIZE, color)
	if selected and _multiple:
		_accent(rect)
	if not actor.is_empty():
		_hits[rect] = actor


func _tag_extent(value: String, actor: Dictionary) -> Vector2:
	return Vector2(_measure(value, TAG_SIZE) + _accent_width(actor) + 10.0, _name_height)


func _signs() -> void:
	for item in _land.signs:
		if item.anchor.distance_to(_hero.position) > 276:
			continue
		var spot := _rig.project(item.anchor, 3.35)
		if _layout.frame.has_point(spot):
			var gate := {}
			if not item.destination.is_empty():
				var point := _points.find("gate_" + item.destination)
				if not point.is_empty() and _at_door(point):
					gate = point
			_tag(item.label, spot, FOCUS if not gate.is_empty() else Ink.GOLD, gate)
	if _land.id == "zhuojun_inn":
		var spot := _rig.project(Inn.plaque(), Inn.WALL_HEIGHT + 0.58)
		if _layout.frame.has_point(spot):
			_tag("醉 雪 客 栈", spot, Ink.GOLD)


func _at_door(gate: Dictionary) -> bool:
	return _hero.position.distance_to(gate.pos) <= Interactions.reach(gate) \
			and (not _sight.is_valid() or _sight.call(_hero.position, gate.pos))


## 主提示保留原文。署名与近处说话者明确相符才用其头顶，否则只在主角附近留一张无尾短笺。
func _notice(hero_head: Vector2) -> void:
	var anchor := hero_head
	var attached := _speaker == "player"
	for mark in _marks:
		if mark.priority > 2 and mark.actor.id != _speaker:
			continue
		var extent := _name_extent(mark.actor) if mark.human else _tag_extent(mark.actor.name, mark.actor)
		var start: Vector2 = mark.head - Vector2(extent.x * 0.5, extent.y + ceilf(_line * 0.22))
		_layout.prefer_clear(Rect2(start, extent).grow(3.0))
		if mark.human and mark.actor.id == _speaker:
			anchor = Vector2(mark.head.x, start.y)
			attached = true
	if not _layout.frame.has_point(anchor):
		anchor = _layout.frame.get_center()
		attached = false
	_bubble(anchor, _speech, true, attached)


func _passage(text: String, width: int) -> Speech.Passage:
	if not _passages.has(text):
		if _passages.size() >= 48:
			_passages.clear()
		_passages[text] = {}
	var sizes: Dictionary = _passages[text]
	if not sizes.has(width):
		sizes[width] = Speech.Passage.new(text, _type, DIALOGUE_SIZE, width)
	return sizes[width]


func _bubble(anchor: Vector2, text: String, primary: bool, attached: bool) -> void:
	var ratios := [0.34, 0.24, 0.49, 0.68] if primary else [0.22, 0.16]
	var best := INF
	var box := Rect2()
	var passage: Speech.Passage
	for mode in (3 if primary else 1):
		var tried := {}
		for ratio: float in ratios:
			var block := _passage(text, floori(_layout.frame.size.x * ratio))
			if tried.has(block.extent):
				continue
			tried[block.extent] = true
			var place := _layout.bubble(anchor, block.extent, primary, mode)
			if not place.has_area():
				continue
			var nearest := anchor.clamp(place.position, place.end)
			var distance := anchor.distance_to(nearest)
			var score := distance + 0.18 * absf(place.get_center().x - anchor.x) + block.extent.y * 0.16
			if score < best:
				best = score
				box = place
				passage = block
			if distance < _line * 0.6:
				break
		if box.has_area():
			break
	if passage == null:
		return
	_layout.keep(box, true)
	var point := anchor if attached else Vector2.INF
	Speech.callout(self, _thought if primary else _paper, box, point, _line * 1.35)
	passage.paint(self, box.position, Ink.BG)


func _is_obscured(pos: Vector2) -> bool:
	if _watch.restricted(pos):
		return false
	for room: Rect2 in _land.rooms:
		if room.has_point(pos) and not room.grow(Grid.TILE * 2.5).has_point(_hero.position):
			return true
	return false
