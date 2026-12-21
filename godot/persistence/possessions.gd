extends RefCounted
const Limits = preload("res://core/limits.gd")
## 装备可以同名叠放。计数物品、战备药、饮食待结算效果与证物各自有独立的约束。
const Fields = preload("res://persistence/fields.gd")
const Preparations = preload("res://story/preparations.gd")
const Evidence = preload("res://story/evidence.gd")
const Trials = preload("res://story/content/trials.gd")

var _db: Dictionary
var _fields: Fields


func _init(catalogue: Dictionary, fields: Fields) -> void:
	_db = catalogue
	_fields = fields


func restore(source: Dictionary, state: Dictionary) -> void:
	state.inventory = _fields.ids(source.get("inventory"), _db.EQUIPMENT, "行囊物品", true)
	state.evidenceBag = _fields.ids(source.get("evidenceBag", ["bronze_token"]), Evidence.ITEMS, "证物")
	state.preparations = _fields.switches(source.get("preparations", {}), "", "战备药")
	state.reserveBlood = _fields.integer(source.get("reserveBlood", 0), 0, Limits.RESERVE, "备用止血散")
	state.reserveQi = _fields.integer(source.get("reserveQi", 0), 0, Limits.RESERVE, "备用回气丸")
	state.items = _stock(source.get("items", {}))
	state.foodEffects = _effects(source.get("foodEffects", {}))


static func check_stock(state: Dictionary, fields: Fields) -> void:
	var supported := Preparations.RESERVES.keys()
	supported.append_array(["revival_powder", "antidote_pill"])
	for key in state.preparations:
		if key not in supported:
			fields.reject("备药栏中有来历不明的记录。")
			return
	for key in supported:
		var extra := Preparations.reserve_count(state, key)
		if extra < 0 or (extra > 0 and not state.preparations.get(key, false)):
			fields.reject("备用药袋与已备好的药物不符。")
			return


## 用于举证的物证不会被消耗。旗标与实物分离会导致玩家无法给出正确答案。
static func check_evidence(state: Dictionary, fields: Fields) -> void:
	for id in Evidence.ITEMS:
		if not String(id).begins_with("ev_"):
			continue
		var flag: String = Evidence.ITEMS[id][0]
		if Evidence.owns(state, id) != state.worldFlags.get(flag, false):
			fields.reject("举证物件与剧情记录不相符。")
			return
	# 同时缺失旗标与实物也会令举证无解。进入不可离场的节点前须满足整案条件。
	var flags: Dictionary = state.worldFlags
	var pending: String = state.get("pendingStory", "")
	if flags.get("FLAG_T1_GRANARY_FIRE", false) and not Evidence.owns(state, "ev_cs_poison_arrow"):
		fields.reject("卢植面前呈验的毒箭记录缺失。")
	if pending.begins_with(Trials.GRANARY.prefix) or flags.get("FLAG_T1_DONG_EXPOSED", false):
		if not Evidence.can_present(state, Trials.GRANARY):
			fields.reject("粮仓案的证物不足。")
	if pending.begins_with(Trials.PRIEST.prefix) or flags.get("FLAG_T1_NIGHT_ALERT", false):
		if not Evidence.can_present(state, Trials.PRIEST):
			fields.reject("东营终审的证物不足。")


func _stock(value: Variant) -> Dictionary:
	var raw := _fields.record(value, "随身物品")
	var result := {}
	for id in raw:
		if not _db.ITEMS.has(id):
			_fields.reject("行囊中有无法识别的物品。")
			return {}
		result[id] = _fields.integer(raw[id], 0, Limits.QUANTITY, "物品份数")
	return result


func _effects(value: Variant) -> Dictionary:
	var raw := _fields.record(value, "饮食")
	var result := {}
	for id in raw:
		if _db.DINING.dishes.get(id, {}).get("encounters", {}).is_empty():
			_fields.reject("饮食出处有误。")
			return {}
		var effect := _fields.record(raw[id], "饮食余效")
		var item := _fields.identifier(effect.get("item"), "饮食余效")
		if not _db.ITEMS.get(item, {}).has("effect") or not effect.get("alert") is bool:
			_fields.reject("饮食余效记录有误。")
			return {}
		result[id] = {
			"item": item,
			"poison": _fields.integer(effect.get("poison"), 0, Limits.TRAINING, "毒术"),
			"alert": effect.alert
		}
	return result
