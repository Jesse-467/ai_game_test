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


func _with_family() -> bool:
	return has(FAMILY) and not has(CHILD_SAFE)


func _with_elder() -> bool:
	return has(ELDER) and not has(ELDER_SAFE)


func _in_care() -> bool:
	return _with_family() or _with_elder()


func _arrive() -> void:
	if _with_family():
		go("t6_shelter_child")
	elif _with_elder():
		go("t6_shelter_elder")


func _receive_family() -> void:
	mark(CHILD_SAFE)
	if _with_elder():
		go("t6_shelter_elder")
	else:
		_finish_handover()


func _receive_elder() -> void:
	mark(ELDER_SAFE)
	_finish_handover()


func _finish_handover() -> void:
	flow.save()
	if not has(CHILD_SAFE):
		flow.bubble("吴普　老人家已安顿妥当。还有一对母女困在烟里！")
	elif not has(ELDER_SAFE):
		flow.bubble("苏清漪　母女俩都安顿好了。去看看棚边那位老人。")
	elif not has("CLUE_T6_BOOKS"):
		flow.bubble("苏清漪　这里有我们照料。快去东观抢救古籍！")
	else:
		flow.bubble("吴普　人和书都救出来了。外头有马蹄声！")


func _escort_note() -> String:
	if _with_family() and _with_elder():
		return "护送母女与老妇回青囊医棚，逐家安置"
	if _with_family():
		return "护送母女回医棚，交给苏清漪" if has(ELDER_SAFE) else "送母女回医棚，也可先搀上老妇同行"
	return "搀扶老妇回医棚，交给吴普" if has(CHILD_SAFE) else "送老妇回医棚，也可先接上母女同行"


func guide() -> Array:
	if not has(CLEAR) or has(RESCUED):
		return []
	if _in_care():
		return ["t6_treatment", _escort_note()]
	if not has(CHILD_SAFE):
		return ["t6_family", "浓烟里还有妇孺，快扶她们到医棚"]
	if not has(ELDER_SAFE):
		return ["t6_elder", "棚边还有走不动的老人，上前搀扶"]
	return []
