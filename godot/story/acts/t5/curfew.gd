extends "res://story/acts/section.gd"
## 宵禁区与相国府共用巡哨。第一处遇袭要交锋，第二处失手只退回墙外，不能借失败越墙。
const CLEAR := "FLAG_T5_CURFEW_CLEAR"
const STUDENTS := {
	"t5_student_one": "FLAG_T5_STUDENT_ONE",
	"t5_student_two": "FLAG_T5_STUDENT_TWO",
	"t5_student_three": "FLAG_T5_STUDENT_THREE",
}
const RESCUE := "FLAG_T5_STUDENTS_SAFE"
const MET := "FLAG_T5_GAOSHUN_MET"
const OPEN := "FLAG_T5_EAVES_OPEN"
const HEARD := "FLAG_T5_MEIWU_NEWS"
const ESCAPED := "FLAG_T5_LEFT_MANSION"
const DEPART := "FLAG_T5_ESCORT_CAO"
const TOKEN := "ev_t4_traitor"


func install() -> void:
	_arrival()
	_rescue()
	_iron_guard()
	_mansion()
	_temple()


func _arrival() -> void:
	point("t4_supplier", "", "", flow.menu.bind("shop", "luoyang_shop"))
	say("t5_arrival", "T5_S00", [
		["narrator", "中平六年秋", "董卓入洛阳，收吕布、杀丁原，废少帝立献帝。西凉铁骑日夜纵马劫掠，四百年帝都一夜化作人间炼狱。", "distant_hoof"],
	], _history)
	say("t5_lu", "T5_S00", [
		["t1_luzhi", "朝堂持节·直斥董卓", "[SHAKE:M]废立之事，岂容将军一人决断！"],
		["t5_household", "风尘仆仆递来手信", "董卓当庭要斩我家尚书，幸有蔡议郎与朝臣拼死力保。卢公已退隐上谷，临行留书一封。"],
		["narrator", "卢植亲笔", "京师已成虎穴，王越老友正在城南旧茶坊等你们接应一位欲行惊天大事的故人！"],
	], complete.bind("CLUE_T5_LU", "接应一事静候武馆传信，先去朱雀坊废宅寻找三名太学生。"),
		{"captions": {"t1_luzhi": {"name": "卢植", "title": "尚书 · 字子干"}}})


func _history() -> void:
	if has("FLAG_LUZHI_CLEARED"):
		go("t5_lu")
	else:
		flow.save()
		flow.toast("朱雀坊宵禁，三名太学生藏进了废宅。")


func _rescue() -> void:
	for id: String in STUDENTS:
		point(id, "", STUDENTS[id], _help.bind(id))
	point("t5_riders", RESCUE, CLEAR, "t5_patrol", 4.0)
	var gate: Dictionary = flow.db.MAPS.luoyang.spawn
	say("t5_patrol", "T5_S00", [
		["t5_riders", "举起火把勒住马", "[EMOTE:!@adversary][SHAKE:M]宵禁令下，还有人敢在朱雀坊走动！"],
		["protagonist", "横剑拦住骑兵", "[FX:slash_arc]一群手无寸铁的读书人，你们也要举刀？！"],
	], fight("t5_curfew_patrol", CLEAR, _patrol_down, {
		"retry": "t5_riders", "fallback": Vector2i(gate.x, gate.y) + Vector2i.UP * 2, "on_withdraw": sites.hold_patrol,
		"hint": "赵云　先退回南门，等这拨巡骑过去再动身。",
		"waiting": "萧七　先别作声，等这拨巡骑过去。"
	}),
		{"encounter": "t5_curfew_patrol"})


func _rescued() -> int:
	var total := 0
	for id in STUDENTS:
		total += int(has(STUDENTS[id]))
	return total


func _help(id: String) -> void:
	mark(STUDENTS[id])
	if _rescued() == STUDENTS.size():
		mark(RESCUE)
	flow.save()
	match id:
		"t5_student_one":
			flow.bubble("太学生　同窗们都在……多谢少侠！" if has(RESCUE) else "太学生　还有同窗躲在隔壁，求少侠别落下人！")
		"t5_student_two":
			flow.bubble("苏清漪　这处擦伤已经包好了，扶着墙慢慢走。")
		"t5_student_three":
			flow.bubble("太学生　这些简牍是先生亲手校过的，我得带着。")
	if has(RESCUE):
		flow.toast("三人都已救出。沿西街走，从西南营口出去。" if has(CLEAR) else "学子都齐了，长街上还有巡骑！")


func _patrol_down() -> void:
	flow.save()
	flow.bubble("赵云　巡骑已退，咱们护送学子从西南营口出城！" if has(RESCUE) else "赵云　巡骑已退，先去废宅把没出来的学子找齐。")


func _iron_guard() -> void:
	point("t5_gaoshun", [CLEAR, RESCUE], MET, "t5_iron", Rect2i(-4, -3, 9, 7))
	say("t5_iron", "T5_S01", [
		["zhao_yun", "望向抢掠难民母女的西凉兵", "住手！"],
		["t5_gaoshun", "寒光斩落·骄兵伏地", "[FX:slash_arc][SHAKE:H]军中纪律，劫掠百姓者斩。", "SFX_SWORD_DRAW"],
		["t5_gaoshun", "收刀擦血·冷眼望来", "尔等持刃夜行洛阳城外，莫非是反抗相国之刺客？留下兵器受查，否则——陷阵营绝不留情！"],
		["protagonist", "抱拳肃然", "将军铁面斩骄兵，林某钦佩！只是相国倒行逆施，我等绝不束手就擒——愿与将军堂堂正正交手三招，若胜，请放我等与难民过关！"],
	], fight("t5_gaoshun_clash", MET, "t5_soldier", {"retry": "t5_gaoshun"}),
		{"encounter": "t5_gaoshun_clash", "prelude_ms": 380})
	say("t5_soldier", "T5_S01", [
		["protagonist", "剑停在高顺肩前三寸·回身护住孩童", "别怕，到我身后来。"],
		["t5_gaoshun", "沉默良久·抱拳侧身", "你们不是草寇……走吧，莫再让某在宵禁时撞见。"],
		["xiao_qi", "取出旧令牌", "走吧。去相国府后墙，找找暗司留下的记号。"],
	])


func _mansion() -> void:
	point("t5_token", MET, "CLUE_T5_WALL", "t5_mark")
	point("t5_climb", "CLUE_T5_WALL", OPEN, "t5_climb")
	point("t5_kitchen", [OPEN, "!" + HEARD], "FLAG_T5_KITCHEN_SETTLED", meal.bind("t5_kitchen", _kitchen))
	point("t5_window", OPEN, HEARD, "t5_talk")
	point("t5_leave", HEARD, ESCAPED, "t5_flee")
	_wall_mark()
	ask("t5_climb", "T5_S02", [
		["mo_heng", "将飞爪交给萧七", "朝旧檐挂。轻些，院里还有狗。"],
	], [["扣紧飞爪，沿墙潜入偏院", complete.bind(OPEN, "避开火光，靠近书房外窗。")], ["暂缓", ""]])
	say("t5_talk", "T5_S02", [
		["t5_li_ru", "书房窗后", "顾沉舟的事，太师的亲兵可安排妥当了？"],
		["t5_pei", "灯影映在窗纸上", "已秘密押解到长安城外的郿坞暗牢。他还活着。"],
		["protagonist", "指节发白·压低声音", "师父还活着！萧七，走！"],
	], complete.bind(HEARD))
	say("t5_flee", "T5_S02", [
		["xiao_qi", "收回飞爪", "墙下有人。且慢，是武馆来的人。"],
		["t5_envoy", "翻墙脱身之际急急迎上", "[EMOTE:!]{change}快去城南破庙！孟德兄孤身献七星宝刀刺董未遂，正被吕布与西凉精骑全城追杀！"],
	], complete.bind(ESCAPED), {}, _message)


func _message() -> Dictionary:
	return {"change": "别去旧茶坊了！" if has("CLUE_T5_LU") else ""}


## 借已有凭据比对，不消耗信物。旧行程若未收录随身令牌，保留萧七直接取牌的入口。
func _wall_mark() -> void:
	ask("t5_mark", "T5_S02", [
		["xiao_qi", "拂开墙上积尘", "这暗记缺了半边。我的旧令牌还在。"],
	], [["取信物，比对墙上的残纹", _compare], ["先藏回墙下", ""]])
	var scene := _scene("t5_compare", "T5_S02", [
		["protagonist", "借月光细看墙痕", "边缘的凹槽只容得下一枚令符。哪件信物背面的纹路能合上？"],
	], {})
	pages.register_proof("t5_compare", scene, ["bronze_token", "ev_t4_trace", TOKEN, "ev_t4_seal"],
		{TOKEN: _token}, "", "t5_mismatch")
	ask("t5_mismatch", "T5_S02", [
		["xiao_qi", "摇头示意", "纹路断在这儿了。想想咱们初见时，我从哪儿逃出来的。"],
	], [["换一件比对", "t5_compare"], ["收好信物，先避一避", ""]])


func _compare() -> void:
	if Evidence.owns(state, TOKEN):
		go("t5_compare")
	else:
		_token()


func _token() -> void:
	flow.sound("SFX_TOKEN_CLICK")
	discover("CLUE_T5_WALL", "萧七　这道暗记与我的旧令牌合得上。叫墨衡备好飞爪。")


func _kitchen(result: Dictionary) -> void:
	if result.get("alert", false):
		_kitchen_alert()


func _kitchen_alert() -> void:
	flags.erase("FLAG_T5_KITCHEN_SETTLED")
	flags.erase("FLAG_T5_KITCHEN_POISONED")
	_outside()


func recover() -> bool:
	# 厨棚失手只惊动巡卒，不留战斗用的余效。明确记为失败的反制才会被带回墙外。
	if place != "luoyang" or has(HEARD) or not has("FLAG_T5_KITCHEN_SETTLED"):
		return false
	if not flags.has("FLAG_T5_KITCHEN_POISONED") or has("FLAG_T5_KITCHEN_POISONED"):
		return false
	_kitchen_alert()
	return true


func _outside() -> void:
	flow.sound("dog_bark")
	flow.relocate(sites.cell_for("t5_token") + Vector2i(-3, 2))
	sites.hold_patrol()
	flow.save()
	flow.bubble("萧七　飞爪还挂在原处。等巡卒走远，从旧檐口进去。")


func spotted() -> bool:
	if place != "luoyang" or sites.patrol_held() or state.get("retryTrigger", "") == "t5_riders":
		return false
	if not has(CLEAR):
		go("t5_patrol")
		return true
	if has(OPEN) and not has(HEARD) and not has("FLAG_T5_KITCHEN_POISONED"):
		_outside()
		return true
	return false


func barred(cell: Vector2i) -> String:
	if place == "luoyang" and grounds.mansion.has_point(cell) and not has(OPEN):
		return "萧七　相府戒备森严，不可从街口直闯。"
	return ""


func _temple() -> void:
	point("t5_cao", ESCAPED, DEPART, "t5_old_friend", 3.5)
	say("t5_old_friend", "T5_S03", [
		["t5_greeting", "青衫单薄·满身泥尘", "哈哈哈哈！林少侠、子龙兄！孟德今日假借献七星宝刀刺那董贼，差半寸便割断老贼咽喉！"],
		["t5_greeting", "仰头大笑", "可惜老贼在铜镜里瞥见了刀光，只得谎称献刀脱身——眼下董卓悬赏千金通缉曹某，城外全是吕布与张辽的铁骑！"],
	], _respond)
	say("t5_reunion", "T5_S03", [
		["t5_greeting", "重重拍在林昭肩上", "长社一别五载，没想到危难之际替曹某断后的还是燕赵故人！只要曹某活着逃到陈留，必散尽家财、矫诏发檄，召天下诸侯共诛董贼！"],
	], _escort)


func _respond() -> void:
	if has("FLAG_T2_CAOCAO_BOND"):
		go("t5_reunion")
	else:
		_escort()


func _escort() -> void:
	complete(DEPART, "护送曹操东行，赶往陈留官道石桥。")


func guide() -> Array:
	if not has(RESCUE):
		var watch := "巡骑已退" if has(CLEAR) else "洛阳宵禁"
		return ["", "%s · 朱雀坊废宅救人 %d/%d" % [watch, _rescued(), STUDENTS.size()]]
	if not has(CLEAR):
		return ["t5_riders", "击退朱雀坊抢掠的巡骑"]
	if not has(MET):
		return ["t5_gaoshun", "护送太学生沿西街去城西南的西凉军营口"]
	if not has("CLUE_T5_WALL"):
		return ["t5_token", "与萧七探查相国府后墙"]
	if not has(OPEN):
		return ["t5_climb", "借飞爪进入相国府偏院"]
	if not has(HEARD):
		if has("FLAG_T5_KITCHEN_POISONED"):
			return ["", "护卫已醉倒，潜至书房窗外听动静"]
		return ["", "沿飞爪入院，避开巡卒潜至书房窗外"]
	if not has(ESCAPED):
		return ["t5_leave", "回到后墙内侧，收起飞爪撤出偏院"]
	if not has(DEPART):
		return ["t5_cao", "到城南破庙接应曹操"]
	return []
