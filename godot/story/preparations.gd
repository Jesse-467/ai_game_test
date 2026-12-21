extends RefCounted
## 每种药先用已备好的一份。野外多得的药放在备用袋，战后自动补上一份。
const RESERVES := {"blood_powder": "reserveBlood", "qi_pill": "reserveQi"}
const FREE_SPAR := ["t1_guanyu_spar", "t3_sunjian_spar", "t4_shia_duel", "t6_ganning_cameo"]


## 数值总表 Tier 5 可无损重试。各卷明确免罚的切磋独立保留，含归为 ELITE 的史阿。
## 只保留自身战备和下次交锋的饮食红利，既往已投出的物品不会返回行囊。
static func keep_after_loss(db: Dictionary, encounter_id: String) -> bool:
	return encounter_id in FREE_SPAR or db.ENCOUNTERS.get(encounter_id, {}).get("tier", "") == "LEGEND"


## 已备好的首份单独存放在 preparations，查询余量时不得重复计算。
static func reserve_count(state: Dictionary, id: String) -> int:
	if id == "revival_powder":
		return int(state.get("storyData", {}).get("revival_stock", 0))
	if RESERVES.has(id):
		return int(state.get(RESERVES[id], 0))
	return 0


static func grant(state: Dictionary, id: String, count: int = 1) -> void:
	if count < 1:
		return
	var ready: Dictionary = state.get("preparations", {})
	var extra := reserve_count(state, id) + count - int(not ready.get(id, false))
	if RESERVES.has(id):
		state[RESERVES[id]] = extra
	elif id == "revival_powder" and extra > 0:
		var amounts: Dictionary = state.get("storyData", {})
		amounts.revival_stock = extra
		state.storyData = amounts
	ready[id] = true
	state.preparations = ready


static func consume(state: Dictionary, encounter: Dictionary) -> void:
	var ready: Dictionary = state.get("preparations", {})
	for id in RESERVES:
		if not ready.get(id, false):
			continue
		var reserve: String = RESERVES[id]
		if reserve_count(state, id) > 0:
			state[reserve] -= 1
		else:
			ready.erase(id)
	ready.erase("antidote_pill")
	if encounter.get("usedRevival", false):
		var amounts: Dictionary = state.get("storyData", {})
		if reserve_count(state, "revival_powder") > 0:
			amounts.revival_stock -= 1
		else:
			ready.erase("revival_powder")
