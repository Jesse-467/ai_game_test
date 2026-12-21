extends RefCounted
## 仓储以件为单位。战利品可与已有装备同名，穿戴时只移走选中的那一件。
## 商店另有全队限购规则，不在战利品或剧情卸装时应用。

const Outcome = preload("res://menus/domain/outcome.gd")
const Party = preload("res://menus/domain/party.gd")
const Stock = preload("res://dining/stock.gd")
const Limits = preload("res://core/limits.gd")
const SLOTS := {"weapon": "兵器", "armor": "护甲", "accessory": "饰品"}

var _items: Dictionary
var _supplies: Dictionary
var _recipes: Dictionary


func _init(catalog: Dictionary) -> void:
	_items = catalog.EQUIPMENT
	_supplies = catalog.ITEMS
	_recipes = catalog.get("RECIPES", {})


func recipes(state: Dictionary) -> Array[String]:
	var choices: Array[String] = []
	for id in _recipes:
		var recipe: Dictionary = _recipes[id]
		if _supplies.has(id) and recipe.flags.has(state.currentSeason) and not Party.find(state, recipe.member).is_empty():
			choices.append(id)
	return choices


func recipe_limit(state: Dictionary, id: String) -> String:
	if id not in recipes(state):
		return "尚未习得"
	if Stock.count(state, id) > 0:
		return "囊中已有"
	if not recipe_remaining(state, id):
		return "本季已制"
	return ""


## 当前持有与当季能否再制是两件事，便于确认消耗最后一份前告知实际余量。
func recipe_remaining(state: Dictionary, id: String) -> bool:
	return id in recipes(state) and not state.worldFlags.get(_recipes[id].flags[state.currentSeason], false)


func prepare(state: Dictionary, id: String) -> Outcome:
	var reason := recipe_limit(state, id)
	if not reason.is_empty():
		return Outcome.new(false, reason)
	var recipe: Dictionary = _recipes[id]
	if not Stock.grant(state, id, recipe.amount):
		return Outcome.new(false, "药囊已满，先整理行囊吧。")
	state.worldFlags[recipe.flags[state.currentSeason]] = true
	return Outcome.new(true, "萧七备下【%s】×%d，收入随身药囊。" % [_supplies[id].name, recipe.amount], "arrayActivate")


static func has_space(state: Dictionary) -> bool:
	return state.inventory.size() < Limits.INVENTORY


func owns(state: Dictionary, id: String) -> bool:
	if id in state.inventory:
		return true
	for member in state.party:
		if id in member.get("equipment", {}).values():
			return true
	return false


func wearer(state: Dictionary, id: String) -> String:
	for member in state.party:
		if id in member.equipment.values():
			return member.name
	return ""


## 同名装备合在一行展示，命令始终指向真实行囊中最前的一件。
func stacks(state: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var grouped := {}
	for index in range(state.inventory.size()):
		var id: String = state.inventory[index]
		if not _items.has(id):
			continue
		if grouped.has(id):
			grouped[id].quantity += 1
			continue
		var row := {"item": _items[id], "index": index, "group": _items[id].slot, "quantity": 1}
		grouped[id] = row
		result.append(row)
	return result


func wear(state: Dictionary, hero_id: String, index: int, id: String) -> Outcome:
	var hero := Party.find(state, hero_id)
	if hero.is_empty() or index < 0 or index >= state.inventory.size():
		return Outcome.new()
	if state.inventory[index] != id or not _items.has(id):
		return Outcome.new()
	var gear: Dictionary = _items[id]
	if not SLOTS.has(gear.slot):
		return Outcome.new()
	var old_item = hero.equipment.get(gear.slot)
	state.inventory.remove_at(index)
	if old_item:
		state.inventory.append(old_item)
	hero.equipment[gear.slot] = id
	return Outcome.new(true, "%s 已穿戴【%s】" % [hero.name, gear.name], "arrayActivate")


func remove(state: Dictionary, hero_id: String, id: String) -> Outcome:
	var hero := Party.find(state, hero_id)
	if hero.is_empty() or not _items.has(id):
		return Outcome.new()
	var slot: String = _items[id].slot
	if not SLOTS.has(slot) or hero.equipment.get(slot) != id:
		return Outcome.new()
	if not has_space(state):
		return Outcome.new(false, "行囊已满。可直接换穿囊中的同类装备。")
	hero.equipment[slot] = null
	state.inventory.append(id)
	return Outcome.new(true, "", "click")
