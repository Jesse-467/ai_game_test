extends RefCounted
## 通过建筑自身的门口进入，退出时回到这扇门前。门槛与贴图无关。
const Grid = preload("res://world/grid.gd")
const Traveler = preload("res://world/traveler.gd")
const District = preload("res://world/district.gd")
const Thresholds = preload("res://core/thresholds.gd")

var _gates: Array[Dictionary] = []


func build(location: Dictionary, land: District) -> void:
	_gates.clear()
	if location.has("parentMap"):
		_portal(location.parentMap, "返回涿郡", Grid.at(location.exit.x, location.exit.y), true)
	for item in land.signs:
		if not item.destination.is_empty():
			_portal(item.destination, item.label, item.door, false)


func _portal(map: String, label: String, foot: Vector2, leaving: bool) -> void:
	_gates.append({
		"id": "gate_" + map, "portal": map, "pos": foot, "name": label,
		"manual": true, "objective": false, "title": "门前", "leaving": leaving,
		"half_span": Vector2(1.5 if leaving else 0.65, 0.46),
		"badge": "出门" if leaving else "入内"
	})


func offer(points: Array[Dictionary], state: Dictionary) -> void:
	if Thresholds.may_cross(state):
		points.append_array(_gates)


func return_point(interior_id: String) -> Vector2:
	for gate in _gates:
		if gate.portal == interior_id:
			return gate.pos + Vector2.DOWN * (2.0 * Grid.TILE)
	return Vector2.INF


## 跨门仅响应朝门行走。沿街横穿、开图、读档或按住反方向时不会误切回去。
func step(point: Vector2, axes: Vector2, state: Dictionary) -> Dictionary:
	# 横向推杆经过门口时，不把少量的纵向偏差当成进出意图。
	if axes.y == 0 or absf(axes.y) < absf(axes.x) or _gates.is_empty() or not Thresholds.may_cross(state):
		return {}
	for gate in _gates:
		if gate.leaving != (axes.y > 0):
			continue
		var offset: Vector2 = point - gate.pos
		if offset.length_squared() > Traveler.INTERACT_DISTANCE ** 2:
			continue
		var half: Vector2 = gate.half_span * Grid.TILE
		if absf(offset.x) < half.x and absf(offset.y) < half.y:
			return gate
	return {}


func allows(target: String, state: Dictionary) -> bool:
	return Thresholds.may_cross(state) and _gates.any(func(gate): return gate.portal == target)
