@tool
extends RefCounted
## 临时换装仅匹配同一幕、同一角色和对应镜头，不替换人物名册上的常服。
const SHEET := "turning_points"
const COURIER := 0
const CAPTIVE := 4
const FREED := 8
const POSE_SLOTS := [1, 2, 3, 2]


static func outfit(profile: String, person: String) -> int:
	if person == "xiao_qi" and profile in ["T4_SWITCH", "T4_CHECK_SEAL"]:
		return COURIER
	if person == "gu_chenzhou" and profile in ["t7_boss_peiwujiu_final", "T7_LAST_WORDS",
			"T7_RESCUE_MASTER", "T7_EMBRACE"]:
		return CAPTIVE
	return -1


static func portrait(step: Dictionary, person: String) -> int:
	var part: String = step.get("scene_part", "")
	var beat: int = step.get("beat", 0)
	if person == "cao_cao_t2" and part == "T2_MEET_CAO" and beat == 0:
		return 15
	match outfit(part, person):
		COURIER: return 12
		CAPTIVE: return 14 if part == "T7_EMBRACE" and beat >= 1 else 13
	return -1


static func pose(first: int, action: int) -> int:
	if first == CAPTIVE:
		return first + [1, 3, 0, 2][action]
	if first == FREED:
		return first + [0, 3, 2, 1][action]
	return first + POSE_SLOTS[action]
