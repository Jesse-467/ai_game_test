extends MarginContainer
## 原生网格分配十八个固定座位。逻辑零列靠前，我方只在绑定座位时做一次镜像。
const Rules = preload("res://battle/rules.gd")
const Field = preload("res://battle/domain/field.gd")
const Cell = preload("res://battle/view/cell.gd")
const Cursor = preload("res://battle/view/board_cursor.gd")
const Figure = preload("res://battle/view/battle_figure.gd")
const Standard = preload("res://battle/view/army_standard.gd")

signal chosen(side: String, row: int, col: int)
signal inspected(unit: Dictionary)
signal moved(from: Vector2i, to: Vector2i, id: String)

var _host
var _rules: Rules
var _cells := {"player": {}, "enemy": {}}
var _seats: Array[Cell] = []
var _figures := {"player": {}, "enemy": {}}
var _hover_side := ""
var _hover_point := Vector2i(-1, -1)
var _hover_id := ""
var _inspected: Dictionary = {}
var _selected: Dictionary = {}
var _preview_skill: Dictionary = {}
var _cursor := Cursor.new()
var _dragging := false
var _phase := ""
@onready var _grids := {"player": $Sides/Player/Grid, "enemy": $Sides/Enemy/Grid}
@onready var _standards := {"player": $Sides/Player/Standard, "enemy": $Sides/Enemy/Standard}
@onready var clashes: Control = %Clashes
var _overlay: Control


func setup(host, battle_rules: Rules, overlay: Control) -> void:
	_host = host
	_rules = battle_rules
	_overlay = overlay
	for side in _grids:
		var standard: Standard = _standards[side]
		standard.setup(side, host.heading_font)
		var grid: GridContainer = _grids[side]
		for actor in _rules.units[side]:
			_figures[side][actor.id] = Figure.new(_host, actor)
		for seat: Cell in grid.get_children():
			var index := seat.get_index()
			var col := index % grid.columns
			var pt := Vector2i(grid.columns - 1 - col if side == "player" else col, floori(float(index) / grid.columns))
			seat.setup(side, pt)
			seat.chosen.connect(chosen.emit)
			seat.pointed.connect(_on_hover)
			seat.moved.connect(moved.emit)
			_cells[side][pt] = seat
			_seats.append(seat)
		grid.sort_children.connect(_on_layout.bind(side))


## 技能、受击与对白统一从实际格子读取相对特效层的位置，窗口变化时不会沿用旧坐标。
func _area(node: Control) -> Rect2:
	var xf := _overlay.get_global_transform().affine_inverse() * node.get_global_transform()
	return xf * Rect2(Vector2.ZERO, node.size)


func side_area(side: String) -> Rect2:
	return _area(_grids[side])


func seat_area(side: String, pt: Vector2i) -> Rect2:
	return _area(_cells[side][pt])


func center_of(side: String, pt: Vector2i) -> Vector2:
	return seat_area(side, pt).get_center()


func paint_indicators(canvas: Control) -> void:
	for cell in _seats:
		if not cell.unit.is_empty():
			cell.paint_readout(canvas, _area(cell).position)


func floating_box(side: String, pt: Vector2i) -> Rect2:
	var seat: Cell = _cells[side][pt]
	var rect := seat.floating_box()
	rect.position += _area(seat).position
	return rect


func clash_origin() -> Vector2:
	return _area(clashes).position


func _on_layout(side: String) -> void:
	for u in _rules.units[side]:
		if u.hp > 0 and _figures[side].has(u.id):
			var figure: Figure = _figures[side][u.id]
			_position(figure, side, Field.coord(u), _rules.phase == "prep")
	_overlay.queue_redraw()
	clashes.queue_redraw()


## 每帧由战斗入口给出已乘倍率的步长，战报、帮助与结果页无需挂起第二套计时器。
func advance(delta: float) -> void:
	if not _rules or _rules.phase == "result":
		return
	for cell in _seats:
		cell.advance(delta)
	_overlay.queue_redraw()


func refresh(inspect: Dictionary, selected: Dictionary) -> void:
	_inspected = inspect
	_selected = selected
	if not _hover_side.is_empty():
		# 震退、阵亡和援兵替位时，旧人物的指向不能成为新人物的默认出招目标。
		var occupant := _rules.field.occupant(_hover_side, _hover_point)
		if occupant.get("id", "") != _hover_id:
			_hover_side = ""
			_hover_id = ""
	if _phase != _rules.phase or _cursor.skill_id != _rules.selected:
		_cursor.clear()
	_phase = _rules.phase
	var prep := _phase == "prep"
	for side in _cells:
		var standard: Standard = _standards[side]
		standard.refresh(_rules)
		var form: Dictionary = _rules.field.formations[side]
		if prep and side == "player":
			form = _rules.field.preview_formation()
		for point in _cells[side]:
			_place(side, point, form, prep)
	_preview_skill = {}
	_update_coverage()
	queue_redraw()


func _place(side: String, point: Vector2i, form: Dictionary, prep: bool) -> void:
	var cell: Cell = _cells[side][point]
	var broken: bool = _rules.field.broken[side]
	var suppressed: bool = side == "enemy" and (_rules.field.enemy_suppressed or (prep and _rules.tactics.suppresses_opening_formation()))
	# 阵眼在布阵期（含空位）与开战后未破阵前常驻于对应地面格；破阵、散阵或封阵时熄灭消失。
	var eye: bool = (not broken) and (not suppressed) and (not form.is_empty()) and form.get("slots", []).any(func(slot): return Field.coord(slot) == point)
	var unit := _rules.field.occupant(side, point)
	if unit.is_empty():
		cell.occupy({}, null, prep, eye, false, false, "", _rules.wait_ms * 0.001)
		return
	if not _figures[side].has(unit.id):
		_figures[side][unit.id] = Figure.new(_host, unit)
	var actor: Figure = _figures[side][unit.id]
	_position(actor, side, point, prep)
	var sheet := _rules.tactics.preview(unit) if prep else unit
	var focus := unit == (_inspected if prep else _rules.active)
	cell.occupy(sheet, actor, prep, eye, focus, prep and unit == _selected, _identity(unit), 0.0)


func _position(actor: Figure, side: String, point: Vector2i, prep: bool) -> void:
	actor.place(point, prep)
	if actor.in_transit():
		actor.realign(center_of(side, actor.departure) - center_of(side, point))


func _identity(unit: Dictionary) -> String:
	var full: String = unit.name
	if full.contains("·"):
		return full.replace("·", " · ")
	var title := ""
	if unit.side == "player":
		title = unit.title
	elif unit.isBoss and not unit.role.contains("阵眼") and not unit.role.begins_with("后排"):
		title = unit.role
	title = title.get_slice("（", 0).strip_edges()
	return full if title.is_empty() or full.contains(title) else "%s · %s" % [title, full.get_slice("（", 0)]


func preview_skill(skill: Dictionary) -> void:
	_preview_skill = skill.duplicate()
	_update_coverage()


func _notification(what: int) -> void:
	if not _rules or _rules.phase != "prep":
		return
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		_dragging = what == NOTIFICATION_DRAG_BEGIN
		_update_coverage()


func _on_hover(side: String, point: Vector2i, entered: bool) -> void:
	if entered:
		_cursor.clear()
		_hover_side = side
		_hover_point = point
		var unit := _rules.field.occupant(side, point)
		_hover_id = unit.get("id", "")
		if _rules.phase == "prep" and not _dragging:
			if not unit.is_empty() and unit != _inspected:
				inspected.emit(unit)
	elif side == _hover_side and point == _hover_point:
		_hover_side = ""
		_hover_id = ""
	_update_coverage()


func _seed_cursor() -> void:
	if not _cursor.side.is_empty():
		return
	# 回车与 I 从同一个指向人物起步，不因键鼠切换跳回本轮行动者。
	var start := pointed_unit()
	if _rules.phase == "prep" and not _selected.is_empty():
		start = _selected
	elif start.is_empty() or start.hp <= 0:
		start = _rules.active
	if not start.is_empty():
		_cursor.point_at(start.side, Field.coord(start))


func clear_cursor() -> void:
	_cursor.clear()


func cancel_drag() -> bool:
	var viewport := get_viewport()
	if not viewport.gui_is_dragging():
		return false
	var token: Variant = viewport.gui_get_drag_data()
	if not token is Dictionary or not token.has("from_cell") or not token.has("unit_id"):
		return false
	viewport.gui_cancel_drag()
	return true


## 查阅始终使用实际人物。布阵时可以查看另一方，而不用先切换到招式栏。
func pointed_unit() -> Dictionary:
	if not _cursor.side.is_empty():
		var keyed := _rules.field.occupant(_cursor.side, _cursor.point)
		if not keyed.is_empty():
			return keyed
	if not _hover_side.is_empty():
		var hovered := _rules.field.occupant(_hover_side, _hover_point)
		if not hovered.is_empty():
			return hovered
	if _rules.phase == "prep":
		return _inspected
	# 战前最后查看的人可能已经离阵。实战空选的 I 与回车从当前出手者开始。
	if _rules.active.get("hp", 0) > 0:
		return _rules.active
	for side in _rules.units:
		for person in _rules.units[side]:
			if person.hp > 0:
				return person
	return {}


func move_cursor(key: int, reverse := false) -> void:
	if _rules.phase not in ["prep", "player"]:
		return
	if _rules.phase == "player" and not _rules.selected.is_empty():
		var skill: Dictionary = _host.db.SKILLS[_rules.selected]
		var side := Field.target_side(_rules.active, skill)
		var valid := _ordered_targets(side, skill)
		if _cursor.side.is_empty() and _hover_side == side and _hover_point in valid:
			_cursor.point_at(side, _hover_point)
		_cursor.skill_id = _rules.selected
		_cursor.move_target(side, valid, key, reverse)
	else:
		_seed_cursor()
		if _rules.phase == "prep" and not _selected.is_empty():
			_cursor.move_preparation(key)
		else:
			_cursor.move_inspection(_rules.field, key, reverse)
		var unit := _rules.field.occupant(_cursor.side, _cursor.point)
		if _rules.phase == "prep" and not unit.is_empty() and unit != _inspected:
			inspected.emit(unit)
	_update_coverage()


func confirm_cursor() -> void:
	if _rules.phase not in ["prep", "player"]:
		return
	if _rules.phase == "player" and not _rules.selected.is_empty():
		if not _confirm_target():
			return
	else:
		_seed_cursor()
	if not _cursor.side.is_empty():
		chosen.emit(_cursor.side, _cursor.point.y, _cursor.point.x)


func _confirm_target() -> bool:
	var skill: Dictionary = _host.db.SKILLS[_rules.selected]
	var side := Field.target_side(_rules.active, skill)
	var valid := _ordered_targets(side, skill)
	if valid.is_empty():
		return false
	if _cursor.side == side and _cursor.point in valid:
		return true
	_cursor.skill_id = _rules.selected
	if _hover_side == side and _hover_point in valid:
		_cursor.point_at(side, _hover_point)
		return true
	_cursor.point_at(side, valid[0])
	_update_coverage()
	# 整队招式无需在等价的落点中反复确认。单点可择多人时，首次只亮起第一人。
	return valid.size() == 1 or skill.shape in ["ally_all", "enemy_all"]


func _ordered_targets(side: String, skill: Dictionary) -> Array:
	var valid := _rules.available_targets(_rules.active, skill)
	valid.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y != b.y:
			return a.y < b.y
		return a.x > b.x if side == "player" else a.x < b.x)
	return valid


func _update_coverage() -> void:
	var targets := []
	var spread := []
	var target_side := ""
	var ally := false
	var dispel := false
	var inspecting := _rules.phase not in ["prep", "result"] and _rules.selected.is_empty()
	if _rules.phase == "player" and not _rules.selected.is_empty():
		var skill: Dictionary = _host.db.SKILLS[_rules.selected]
		target_side = Field.target_side(_rules.active, skill)
		ally = skill.targetSide == "ally"
		dispel = skill.has("dispel")
		targets = _rules.available_targets(_rules.active, skill)
		if _cursor.side == target_side and _cursor.point in targets:
			spread = Field.affected(skill, _cursor.point)
		elif _hover_side == target_side and _hover_point in targets:
			spread = Field.affected(skill, _hover_point)
		elif targets.size() == 1:
			spread = Field.affected(skill, targets[0])
	elif _rules.phase == "prep" and not _preview_skill.is_empty() and not _inspected.is_empty():
		target_side = Field.target_side(_inspected, _preview_skill)
		ally = _preview_skill.targetSide == "ally"
		dispel = _preview_skill.has("dispel")
		targets = _rules.available_targets(_inspected, _preview_skill)
		if not targets.is_empty():
			spread = Field.affected(_preview_skill, targets[0])
	for side in _cells:
		var placing: bool = side == "player" and _rules.phase == "prep" and (_dragging or not _selected.is_empty())
		for point in _cells[side]:
			var cell: Cell = _cells[side][point]
			var keyed: bool = side == _cursor.side and point == _cursor.point
			cell.pointer_active(_cursor.side.is_empty() and side == _hover_side and point == _hover_point)
			cell.set_preview(side == target_side and point in targets, side == target_side and point in spread,
				ally, keyed, placing, inspecting, dispel)
	_overlay.queue_redraw()


func lunge(unit: Dictionary, _speed: float) -> void:
	var body: Figure = _figures[unit.side].get(unit.id)
	if body:
		body.lunge(_rules.field.skills[_rules.selected])


func flinch(side: String, point: Vector2i, speed: float, id: String = "") -> void:
	var actor_id: String = id if not id.is_empty() else _cells[side][point].unit.get("id", "")
	var body: Figure = _figures[side].get(actor_id)
	if body:
		body.recoil(speed)
