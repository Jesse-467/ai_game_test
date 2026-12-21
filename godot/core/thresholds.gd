extends RefCounted
## 涿郡院门在序章伏击解决，或第一幕获准返城之后开放。进门不构成行脚图旅行。
static func unlocked(state: Dictionary) -> bool:
	match state.get("currentSeason", ""):
		"T0":
			return int(state.get("t0Stage", 0)) >= 3
		"T1":
			return state.get("worldFlags", {}).get("FLAG_T1_ZHAOYUN_JOINED", false)
	return false


static func may_cross(state: Dictionary) -> bool:
	return unlocked(state) and state.get("pendingStory", "").is_empty()
