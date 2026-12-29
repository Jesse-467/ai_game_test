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


## 临阵让位先只排名字，供邀请对白、编队预览与正式出战共用。指定同伴不会挤走彼此。
static func with_guest_ids(state: Dictionary, guests: Array, templates: Dictionary) -> Array[String]:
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
	return selected


## 只有需要实际参战人物时才复制外援模板。
static func with_guests(state: Dictionary, guests: Array, templates: Dictionary) -> Array[Dictionary]:
	var selected := with_guest_ids(state, guests, templates)
	var result: Array[Dictionary] = []
	for id in selected:
		var member := Party.find(state, id)
		result.append(member if not member.is_empty() else templates[id].duplicate(true))
	return result


## 两人都出阵时只交换顺序。队伍里的储备成员则只补指定名额，名册本身保持不动。
static func proposed(state: Dictionary, incoming_id: String, outgoing_id: String) -> Array[String]:
	var order := ids(state)
	var slot := order.find(outgoing_id)
	if slot < 0 or incoming_id == outgoing_id or Party.find(state, incoming_id).is_empty():
		return []
	var previous := order.find(incoming_id)
	if previous >= 0:
		order[previous] = outgoing_id
	order[slot] = incoming_id
	return order


## 对照页签发的顺序必须仍有效，防止换人后用旧指令反向对调。
static func arrange(state: Dictionary, incoming_id: String, outgoing_id: String, expected: Array[String]) -> Outcome:
	if ids(state) != expected:
		return Outcome.new()
	var next := proposed(state, incoming_id, outgoing_id)
	if next.is_empty():
		return Outcome.new()
	var incoming := Party.find(state, incoming_id)
	var outgoing := Party.find(state, outgoing_id)
	state.lineup = next
	if incoming_id in expected:
		return Outcome.new(true, "%s与%s调换了出阵次序。" % [incoming.name, outgoing.name], "click")
	return Outcome.new(true, "%s 上阵，%s 暂候。" % [incoming.name, outgoing.name], "arrayActivate")


static func replace(state: Dictionary, incoming_id: String, outgoing_id: String) -> Outcome:
	var order := ids(state)
	if incoming_id in order:
		return Outcome.new()
	return arrange(state, incoming_id, outgoing_id, order)
