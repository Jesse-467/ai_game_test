extends RefCounted
## 一次换位或入阵只产生一步。实际格位、名册中的默认站位、外援手调站位分别记忆。
## 例如某个队员开场因重位被临时挪开，撤销时不应把补位结果写进他的名册。
const Rules = preload("res://battle/rules.gd")
const Field = preload("res://battle/domain/field.gd")
const LIMIT := 32

var guest_seats: Dictionary = {}
var _rules: Rules
var _member: Callable
var _steps: Array[Dictionary] = []
var _index := 0


func _init(rules: Rules, find_member: Callable) -> void:
	_rules = rules
	_member = find_member
	_steps.append(_snapshot())


func _snapshot() -> Dictionary:
	var seats := {}
	var defaults := {}
	for unit in _rules.units.player:
		seats[unit.id] = Field.coord(unit)
		var person: Dictionary = _member.call(unit.id)
		if not person.is_empty():
			defaults[unit.id] = person.defaultPos.duplicate()
	return {
		"seats": seats, "defaults": defaults, "guests": guest_seats.duplicate(true),
		"preview": _rules.field.preview_id
	}


## 只接纳布阵指令发出的落位事件。预览、点人、战中震退、原地入阵不能冲掉重做分支。
func record(events: Array[Dictionary]) -> void:
	if _rules.phase != "prep":
		return
	var placed := false
	for event in events:
		if event.kind != "placement":
			continue
		placed = true
		var point := {"row": event.row, "col": event.col}
		var member: Dictionary = _member.call(event.id)
		if member.is_empty():
			guest_seats[event.id] = point
		else:
			member.defaultPos = point
	if not placed:
		return
	var step := _snapshot()
	var previous := _steps[_index]
	if step.seats == previous.seats and step.defaults == previous.defaults and step.guests == previous.guests:
		return
	_steps.resize(_index + 1)
	_steps.append(step)
	if _steps.size() > LIMIT + 1:
		_steps.pop_front()
	_index = _steps.size() - 1


func can_step(delta: int) -> bool:
	return _rules.phase == "prep" and absi(delta) == 1 and _index + delta >= 0 and _index + delta < _steps.size()


func step_by(delta: int) -> bool:
	if not can_step(delta):
		return false
	var step := _steps[_index + delta]
	if not _rules.field.restore_deployment(step.seats, step.preview):
		return false
	for id in step.defaults:
		var member: Dictionary = _member.call(id)
		if not member.is_empty():
			member.defaultPos = step.defaults[id].duplicate()
	guest_seats = step.guests.duplicate(true)
	_index += delta
	return true
