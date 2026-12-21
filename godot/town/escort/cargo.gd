extends RefCounted
## 货物种类、装车点与随行时段。跨区后在新地点接队，不记录运送终点或路线。
const MEDICINE := {
	"id": "t2_medicine_cart", "origin": "t2_medicine_cart", "name": "运药木车",
	"cargo": "medicine", "season": "T2", "loaded": "FLAG_T2_MEDICINE_LOADED",
	"unloaded": ["FLAG_T2_MEDICINE_RETURN"]
}
const GRAIN := {
	"id": "t6_grain_cart", "origin": "t6_merchant", "name": "赈粮车",
	"cargo": "grain", "season": "T6", "loaded": "FLAG_T6_GRAIN_RESTORED",
	"unloaded": ["FLAG_T6_GRAIN_DELIVERED", "FLAG_T6_SUN_MET"]
}
const BY_REGION := {"changshe_market": MEDICINE, "suanzao": GRAIN, "yangren": GRAIN}


static func active(order: Dictionary, state: Dictionary) -> bool:
	var flags: Dictionary = state.worldFlags
	if state.currentSeason != order.season or not flags.get(order.loaded, false):
		return false
	for key in order.unloaded:
		if flags.get(key, false):
			return false
	return true
