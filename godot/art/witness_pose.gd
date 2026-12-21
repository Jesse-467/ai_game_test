@tool
extends RefCounted
## 只供特定时段的场上人物与分镜使用。在营中、离牢后与正常出战时不会套上囚衣。
const ROW := {"t4_chain": 0, "t6_wounded": 1, "t7_cai_yong": 2, "t3_cage": 3}
const METRES := 1.29
const CYCLE := [0, 0, 3, 1, 2, 1, 3, 0]
var _frames: Array[Texture2D] = []


func _init(sheets, id: String) -> void:
	for n in 4:
		_frames.append(sheets.tile("witness_poses", int(ROW[id]) * 4 + n))


func picture(seconds: float) -> Texture2D:
	var moment := posmod(floori(seconds / 0.468), CYCLE.size())
	return _frames[CYCLE[moment]]


static func during(profile: String, role: String) -> String:
	match role:
		"xu_shu":
			if profile in ["T4_CHOOSE", "T4_FORBEAR", "T4_CHAIN", "t4_xushu_rescue"]:
				return "t4_chain"
		"t6_veteran":
			if profile in ["T6_HOLDOUT", "T6_WRAP", "T6_PROMISE"]:
				return "t6_wounded"
		"t7_cai_yong":
			if profile == "T7_MANUSCRIPT":
				return "t7_cai_yong"
		"t1_luzhi":
			if profile == "T3_LU":
				return "t3_cage"
	return ""
