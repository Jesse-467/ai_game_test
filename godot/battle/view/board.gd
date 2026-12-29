extends MarginContainer
## 原生网格分配十八个固定座位。逻辑零列靠前，我方只在绑定座位时做一次镜像。
const Rules = preload("res://battle/rules.gd")
const Field = preload("res://battle/domain/field.gd")
const Cell = preload("res://battle/view/cell.gd")
const Cursor = preload("res://battle/view/board_cursor.gd")
const Aim = preload("res://battle/view/target_aim.gd")
const Forecast = preload("res://battle/view/target_forecast.gd")
const Figure = preload("res://battle/view/battle_figure.gd")
const Standard = preload("res://battle/view/army_standard.gd")

signal chosen(side: String, row: int, col: int)
signal inspected(unit: Dictionary)
signal moved(from: Vector2i, to: Vector2i, id: String)
signal forecast_changed(forecast: Forecast)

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
var _reading: Dictionary = {}
var _preview_skill: Dictionary = {}
var _aim: Aim
var _cursor := Cursor.new()
var _dragging := false
var _phase := ""
var _command_id := ""
var _gamepad := false
var _shake := 1.0
var flash_scale := 1.0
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


## 命中白光和人物震动各自衰减。光效层保留兵器轨迹，血气、字影和选中提示另画。
func set_effect_intensity(shake: float, flash: float) -> void:
	_shake = shake
	flash_scale = flash
	clashes.self_modulate.a = lerpf(0.55, 1.0, flash)
	for side in _figures:
		for body: Figure in _figures[side].values():
			body.shake_scale = shake
			body.flash_scale = flash
	for seat in _seats:
		seat.queue_redraw()
	clashes.queue_redraw()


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


## 布阵时仅移动视线，不重算站位、首轮顺序和两军的所有临时面板。
func focus_person(unit: Dictionary) -> void:
	if not _inspected.is_empty():
		_cells[_inspected.side][Field.coord(_inspected)].focused = false
	_inspected = unit
	_cells[unit.side][Field.coord(unit)].focused = true
	_overlay.queue_redraw()


func refresh(inspect: Dictionary, selected: Dictionary, opening: Array) -> void:
	_inspected = inspect
	_selected = selected
	if not _hover_side.is_empty():
		# 震退、阵亡和援兵替位时，旧人物的指向不能成为新人物的默认出招目标。
		var occupant := _rules.field.occupant(_hover_side, _hover_point)
		if occupant.get("id", "") != _hover_id:
			_hover_side = ""
			_hover_id = ""
	var next_command := _rules.selected if _rules.aiming() else ""
	if _phase != _rules.phase or _command_id != next_command:
		_cursor.clear()
		_command_id = next_command
		if _rules.aiming():
			# 前一招的鼠标落点不能默认为这次隔山指定技的确认目标。
			_hover_side = ""
			_hover_id = ""
	_phase = _rules.phase
	var prep := _phase == "prep"
	var staged := {"player": {}, "enemy": {}}
	for index in opening.size():
		var sheet: Dictionary = opening[index]
		# 名次只保存在首轮面板副本，不写入实际角色。
		sheet.openingRank = index + 1
		staged[sheet.side][Field.coord(sheet)] = sheet
	for side in _cells:
		var standard: Standard = _standards[side]
		standard.refresh(_rules)
		var form: Dictionary = _rules.field.formations[side]
		if prep and side == "player":
			form = _rules.field.preview_formation()
		for point in _cells[side]:
			_place(side, point, form, prep, staged[side].get(point, {}))
	_preview_skill = {}
	_update_coverage()
	queue_redraw()


func _place(side: String, point: Vector2i, form: Dictionary, prep: bool, opening: Dictionary) -> void:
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
		var figure := Figure.new(_host, unit)
		figure.shake_scale = _shake
		figure.flash_scale = flash_scale
		_figures[side][unit.id] = figure
	var actor: Figure = _figures[side][unit.id]
	_position(actor, side, point, prep)
	var sheet := opening if prep else unit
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
	if _gamepad:
		return
	if entered:
		if _reading.is_empty():
			_cursor.clear()
		_hover_side = side
		_hover_point = point
		var unit := _rules.field.occupant(side, point)
		_hover_id = unit.get("id", "")
		if _rules.phase == "prep" and not _dragging and _reading.is_empty() and _selected.is_empty():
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


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if enabled and not _hover_side.is_empty():
		_hover_side = ""
		_hover_id = ""
		_update_coverage()


## 进入札记、战报或确认页时，先前按住的格子和拖影不能穿过浮层提交。
func release_pointer() -> void:
	cancel_drag()
	for cell in _seats:
		cell.release_pointer()


func reading(unit: Dictionary) -> void:
	release_pointer()
	_reading = unit
	for cell in _seats:
		cell.reading = not unit.is_empty()
	_update_coverage()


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
	if _rules.aiming():
		if not _aim:
			return
		if _cursor.side.is_empty() and _hover_side == _aim.side and _hover_point in _aim.legal:
			_cursor.point_at(_aim.side, _hover_point)
		_cursor.move_target(_aim.side, _aim.legal, key, reverse)
	else:
		_seed_cursor()
		if _rules.phase == "prep" and not _selected.is_empty():
			_cursor.move_preparation(key)
		else:
			_cursor.move_inspection(_rules.field, key, reverse)
		var unit := _rules.field.occupant(_cursor.side, _cursor.point)
		if _rules.phase == "prep" and _selected.is_empty() and not unit.is_empty() and unit != _inspected:
			inspected.emit(unit)
	_update_coverage()


func confirm_cursor() -> void:
	if _rules.phase not in ["prep", "player"]:
		return
	if _rules.aiming():
		if not _confirm_target():
			return
	else:
		_seed_cursor()
	if not _cursor.side.is_empty():
		chosen.emit(_cursor.side, _cursor.point.y, _cursor.point.x)


func _confirm_target() -> bool:
	if not _aim or _aim.legal.is_empty():
		return false
	if _aim.ready():
		_cursor.point_at(_aim.side, _aim.point)
		return true
	# 首次确认只把光标移至第一个有效目标。下一次确认才会实际出招。
	_cursor.point_at(_aim.side, _aim.legal[0])
	_update_coverage()
	return false


func _read_aim() -> Aim:
	if _rules.aiming():
		var skill: Dictionary = _rules.field.skills[_rules.selected]
		if not _cursor.side.is_empty():
			return Aim.new(_rules.field, _rules.active, skill, _cursor.side, _cursor.point)
		return Aim.new(_rules.field, _rules.active, skill, _hover_side, _hover_point)
	if _rules.phase == "prep" and not _preview_skill.is_empty() and not _inspected.is_empty():
		return Aim.new(_rules.field, _inspected, _preview_skill, "", Aim.NONE, true)
	return null


func _update_coverage() -> void:
	_aim = _read_aim()
	var forecast: Forecast = Forecast.new(_rules, _aim) if _rules.aiming() else null
	var ally: bool = _aim != null and _aim.skill.targetSide == "ally"
	var dispel: bool = _aim != null and _aim.skill.has("dispel")
	var inspecting := _rules.can_inspect()
	for side in _cells:
		var target_side: bool = _aim != null and side == _aim.side
		var placing: bool = side == "player" and _rules.phase == "prep" and _reading.is_empty() \
				and (_dragging or not _selected.is_empty())
		for point in _cells[side]:
			var cell: Cell = _cells[side][point]
			var keyed: bool = side == _cursor.side and point == _cursor.point
			if not _reading.is_empty():
				keyed = side == _reading.side and point == Field.coord(_reading)
			elif target_side and _rules.aiming() and _aim.ready() and not _aim.all:
				keyed = point == _aim.point
			cell.pointer_active(_cursor.side.is_empty() and side == _hover_side and point == _hover_point)
			cell.preview_hp(forecast.hp.get(point, Vector2i.ZERO) if forecast and target_side else Vector2i.ZERO)
			cell.set_preview(target_side and point in _aim.legal, target_side and point in _aim.spread,
				ally, keyed, placing, inspecting, dispel)
	forecast_changed.emit(forecast)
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
