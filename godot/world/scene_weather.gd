@tool
extends RefCounted
## 地区底图由时节决定。晴雨、入夜与黎明则取剧情已经提交的事实。
## 只提供环境选择，不改交互、存档、地面或夜巡警戒。
const District = preload("res://world/district.gd")


static func resolve(district: District, flags: Dictionary) -> String:
	match district.id:
		"changshe_market":
			if flags.get("FLAG_T2_PLAGUE_CURED", false) and not flags.get("FLAG_T2_QINGYI_TRUTH", false):
				return "storm"
			if flags.get("FLAG_T2_HUA_MET", false) and not flags.get("FLAG_T2_MEDICINE_RETURN", false):
				return "moon"
		"wancheng":
			if flags.get("FLAG_T3_WANCHENG_WON", false):
				return "evening"
			if flags.get("FLAG_T3_SUN_MET", false):
				return "moon"
		"luoyang_ruins":
			if flags.get("FLAG_T6_DECIDED", false):
				return "moon"
		"changan":
			if flags.get("FLAG_CHANGAN_SAVED", false):
				return "sunset"
			if flags.get("FLAG_T7_GATE_ALERT", false) or flags.get("FLAG_T7_JAIL_DONE", false):
				return "siege"
			if flags.get("FLAG_T7_AID_CAI", false):
				return "moon"
			if flags.get("FLAG_T7_DONG_DEAD", false):
				return "summer"
			if flags.get("FLAG_T7_FAREWELL_WINE_SETTLED", false):
				return "moon"
	return district.climate
