extends RefCounted
## 商店、返店以及酒食付款共享同一处经营资格。地点与掌柜编号取自商铺目录。

const Thresholds = preload("res://core/thresholds.gd")


static func available(state: Dictionary, db: Dictionary, id: String) -> bool:
	var vendor: Dictionary = db.SHOPS.get(id, {})
	var region: String = state.get("currentMapId", "")
	if region.is_empty() or vendor.get("map") != region or not state.get("pendingStory", "").is_empty():
		return false
	var area: Dictionary = db.MAPS.get(region, {})
	if not area.get("themes", {}).has(state.get("currentSeason", "")):
		return false
	if vendor.has("closesOn") and state.worldFlags.get(vendor.closesOn, false):
		return false
	if area.has("parentMap") and not Thresholds.unlocked(state):
		return false
	if state.currentSeason == "T1" and not state.worldFlags.get("FLAG_T1_ZHAOYUN_JOINED", false):
		return false
	if region == "guangzong_camp" and not state.worldFlags.get("FLAG_T1_CAMP_GATE", false):
		return false
	for person in area.get("npcs", []):
		if person.id == vendor.get("npc"):
			return true
	return false
