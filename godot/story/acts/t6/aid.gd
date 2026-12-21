extends "res://story/acts/section.gd"
## 太学旧医棚。可以单独接人，也可以两家同送。只有在棚下亲手交接才算救护完毕。
const CLEAR := "FLAG_T6_CLEARED_RUBBLE"
const RESCUED := "FLAG_T6_FIRE_SAVED"
const FAMILY := "FLAG_T6_FAMILY_ESCORT"
const ELDER := "FLAG_T6_ELDER_ESCORT"
const CHILD_SAFE := "FLAG_T6_FAMILY_AID"
const ELDER_SAFE := "FLAG_T6_ELDER_AID"


func install() -> void:
	point("t6_family", [CLEAR, "!" + RESCUED], FAMILY, _lead.bind(true))
	point("t6_elder", [CLEAR, "!" + RESCUED], ELDER, _lead.bind(false))
	point("t6_treatment", _in_care, RESCUED, _arrive)
	ask("t6_shelter_child", "T6_S03", [
		["su_qingyi", "在医棚里伸出双手", "师弟，孩子交给我，快扶她母亲坐下。"],
	], [["把孩子交给师姐，搀妇人坐下", _receive_family]])
	ask("t6_shelter_elder", "T6_S03", [
		["wu_pu", "端水迎到棚前", "这边还有地方。老人家，慢些。"],
	], [["与吴普一起扶老人进棚", _receive_elder]])


func _lead(family: bool) -> void:
	if family:
		discover(FAMILY, "林昭　孩子，牵紧我的手。跟着我，去棚下！")
	else:
		discover(ELDER, "林昭　老人家，扶着我的手。医棚就在前面。")


func _in_care() -> bool:
	return (has(FAMILY) and not has(CHILD_SAFE)) or (has(ELDER) and not has(ELDER_SAFE))


func _arrive() -> void:
	if has(FAMILY) and not has(CHILD_SAFE):
		go("t6_shelter_child")
	elif has(ELDER) and not has(ELDER_SAFE):
		go("t6_shelter_elder")


func _receive_family() -> void:
	mark(CHILD_SAFE)
	if has(ELDER) and not has(ELDER_SAFE):
		go("t6_shelter_elder")
	else:
		flow.save()


func _receive_elder() -> void:
	complete(ELDER_SAFE)


func guide() -> Array:
	if not has(CLEAR) or has(RESCUED):
		return []
	if _in_care():
		return ["t6_treatment", "搀扶乡亲回青囊医棚，交给苏清漪与吴普"]
	if not has(CHILD_SAFE):
		return ["t6_family", "浓烟里还有妇孺，快扶她们到医棚"]
	if not has(ELDER_SAFE):
		return ["t6_elder", "棚边还有走不动的老人，上前搀扶"]
	return []
