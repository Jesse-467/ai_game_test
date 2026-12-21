extends RefCounted
## 由“节点、物品、角色毒术、是否识破”四项生成本场临时修正。
## 读档数据不直接携带战斗数值，效果上限和作用对象均来自 items.json。

const WEST := "t0_poison_wine"
const VAT := "t1_water_vat"
const WARM := "FLAG_DINING_WARM"
const ENERGY := "FLAG_DINING_ENERGY"
const SCOUT_DONE := "FLAG_DINING_SCOUT_DONE"


## 正常反制只作用于约定敌人。若被识破，则由当下拦路的第一支人马承接警报。
## 开战、败后重开与移除余效三处须在改变章节进度之前使用这个判断。
static func applies(state: Dictionary, site: String, dish: Dictionary, encounter_id: String) -> bool:
	var effect: Dictionary = state.get("foodEffects", {}).get(site, {})
	if effect.get("alert", false) and dish.has("alertBeforeFlag") \
			and not state.worldFlags.get(dish.alertBeforeFlag, false):
		return encounter_id == dish.alertBeforeBattle
	return dish.get("encounters", {}).has(encounter_id)


static func for_battle(state: Dictionary, db: Dictionary, encounter_id: String) -> Array[Dictionary]:
	var modifiers: Array[Dictionary] = []
	var rules: Dictionary = db.get("DINING", {})
	if rules.is_empty():
		return modifiers
	for key in rules.gifts:
		if state.worldFlags.get(key, false):
			modifiers.append(rules.gifts[key].duplicate(true))
	var pending: Dictionary = state.get("foodEffects", {})
	for site in pending:
		var dish: Dictionary = rules.dishes.get(site, {})
		var battles: Dictionary = dish.get("encounters", {})
		if not applies(state, site, dish, encounter_id):
			continue
		if encounter_id == "t1_night_scout" and state.worldFlags.get(SCOUT_DONE, false):
			continue
		var result: Dictionary = pending[site]
		if result.alert:
			# 警报仅涉及当场遭遇，不会波及后续其他交锋。
			if not (site == VAT and encounter_id == "t1_boss_zhangliang"):
				modifiers.append(rules.alert.duplicate(true))
			continue
		var item: Dictionary = db.ITEMS.get(result.item, {})
		if not item.has("effect"):
			continue
		var effect := scaled(item, result.poison, rules.checks)
		var exposure: String = dish.get("challenge", {}).get("exposure", "")
		if exposure == result.item and state.worldFlags.get(dish.get("consumeFlag", ""), false):
			effect.target = "player"
		elif not battles[encounter_id].is_empty():
			effect.unitIds = battles[encounter_id].duplicate()
		modifiers.append(effect)
	return modifiers


static func scaled(item: Dictionary, poison: int, checks: Dictionary) -> Dictionary:
	var effect: Dictionary = item.effect.duplicate()
	var strength := 1.0 + poison / float(checks.strengthDivisor)
	for key in item.scales:
		var scale: Dictionary = item.scales[key]
		var raw: float = scale.base * strength
		if scale.has("limit"):
			raw = clampf(raw, -float(scale.limit), float(scale.limit))
		if scale.get("integer", false):
			effect[key] = roundi(raw)
		else:
			effect[key] = raw
	return effect


## 只在实际战斗结算调用。无损重挑战保留下一战食物，针对该场的反制仍须结清。
## 广宗巡兵水缸在巡哨和外围符兵间各保留一次。
static func settle(state: Dictionary, encounter_id: String, db: Dictionary = {},
		keep_gifts: bool = false) -> void:
	var pending: Dictionary = state.get("foodEffects", {})
	if not keep_gifts:
		state.worldFlags.erase(WARM)
		state.worldFlags.erase(ENERGY)
	match encounter_id:
		"t0_ambush":
			pending.erase(WEST)
		"t1_night_scout":
			if pending.has(VAT):
				state.worldFlags[SCOUT_DONE] = true
				if pending[VAT].alert:
					pending.erase(VAT)
		"t1_boss_zhangliang":
			pending.erase(VAT)
			state.worldFlags.erase(SCOUT_DONE)
	# 其余单战结算点从饮食表找目标，和战前读取共用同一份关联。
	var dishes: Dictionary = db.get("DINING", {}).get("dishes", {})
	for site in pending.keys():
		if site in [WEST, VAT]:
			continue
		if applies(state, site, dishes.get(site, {}), encounter_id):
			pending.erase(site)
