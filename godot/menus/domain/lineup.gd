extends RefCounted
## 同行名册与上阵名单分离。切换同伴只改出战顺序，不改变剧情、背包或经验顺序。

const Outcome = preload("res://menus/domain/outcome.gd")
const Party = preload("res://menus/domain/party.gd")
const Limits = preload("res://core/limits.gd")
const LIMIT := Limits.LINEUP


## 缺省取同行顺序。人员离开时忽略失效位置，新同伴只补空缺。
static func ids(state: Dictionary) -> Array[String]:
	var order: Array[String] = []
	for id in state.get("lineup", []):
		if order.size() >= LIMIT:
			break
		if id not in order and not Party.find(state, id).is_empty():
			order.append(id)
	for hero in state.party:
		if order.size() >= LIMIT:
			break
		if hero.id not in order:
			order.append(hero.id)
	return order


static func fighters(state: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in ids(state):
		result.append(Party.find(state, id))
	return result


## 战前需要指定同伴或助战者时，保留其余选中的成员与次序。助战只使用模板副本。
static func with_guests(state: Dictionary, guests: Array, templates: Dictionary) -> Array[Dictionary]:
	var selected := ids(state)
	for id in guests:
		if id in selected or not templates.has(id):
			continue
		if selected.size() >= LIMIT:
			for index in range(selected.size() - 1, -1, -1):
				if selected[index] not in guests:
					selected.remove_at(index)
					break
		if selected.size() < LIMIT:
			selected.append(id)
	var result: Array[Dictionary] = []
	for id in selected:
		var member := Party.find(state, id)
		result.append(member if not member.is_empty() else templates[id].duplicate(true))
	return result


## 只允许用当前后备换下仍在阵中的队员。重复提交旧按钮不会交换第二次。
static func replace(state: Dictionary, incoming_id: String, outgoing_id: String) -> Outcome:
	var order := ids(state)
	var slot := order.find(outgoing_id)
	var incoming := Party.find(state, incoming_id)
	if slot < 0 or incoming_id in order or incoming.is_empty():
		return Outcome.new()
	var outgoing := Party.find(state, outgoing_id)
	order[slot] = incoming_id
	state.lineup = order
	return Outcome.new(true, "%s 上阵，%s 暂候。" % [incoming.name, outgoing.name], "arrayActivate")
