extends "res://story/acts/section.gd"
## 北海收托，返回洛阳公车门实操截书、易容、调包。若未受托则不插入主线。
const TAKEN := "FLAG_T4_BEIHAI_ACCEPTED"
const MET := "FLAG_T4_ARCHER_MET"
const READY := "FLAG_T4_BEIHAI_DEPART"
const MEMORIAL := "CLUE_T4_MEMORIAL"
const DISGUISED := "FLAG_T4_BEIHAI_DISGUISED"
const SUBSTITUTED := "FLAG_T4_SUBSTITUTED"
const JOINED := "FLAG_T4_TAISHICI_JOINED"
const BEFORE := "!FLAG_T4_COUP"
const ARCHER_SHOT := [
	{"op": "actor_attack_fx", "actor": "companion", "target": "guard", "effect": "arrow_volley",
		"color": "gold", "durationMs": 455},
]


func install() -> void:
	point("t4_taishi", ["FLAG_XUSHU_FREE", BEFORE], TAKEN, "t4_beihai")
	point("t4_petition", [TAKEN, BEFORE], "CLUE_T4_BEIHAI", _petition)
	point("t4_desk", ["CLUE_T4_BEIHAI", BEFORE], READY, "t4_course")
	point("t4_post", [READY, BEFORE, _at_desk], SUBSTITUTED, _post)
	sites.verbs("t4_post", {DISGUISED: "调包"})
	point("t4_mask", [MEMORIAL, BEFORE, "!" + SUBSTITUTED], DISGUISED, "t4_disguise")
	point("t4_wood", [SUBSTITUTED, BEFORE], JOINED, "t4_forest", 4.0)
	_contract()
	_switch()


func _contract() -> void:
	ask("t4_beihai", "T4_S05", [
		["t4_archer", "持弓拱手", "东莱太史慈，字子义。北海相托我奏事洛阳，青州刺史却先遣了人去。若叫那份恶状先入公车门，这场弹劾贪官的官司，便要倒过来了。"],
	], [["接下北海所托", _answer.bind(true)], ["稍候再来", _answer.bind(false)]])
	say("t4_course", "T4_S05", [
		["t4_desk", "沿驿道指向西面", "刺史使者已先行一步，要往洛阳公车门递文书。"],
		["t4_archer", "束紧弓袋", "事不宜迟。公车门前会合！"],
	], complete.bind(READY))


func _answer(accept: bool) -> void:
	# 太史慈已通名。相识、接托和入队各有时点，单是走到州驿不计。
	mark(MET)
	if accept:
		complete(TAKEN, "去郡署看一看北海的章表。")
	else:
		flow.save()


func _petition() -> void:
	discover("CLUE_T4_BEIHAI", "林昭　青州刺史护着的这名贪官，与暗司也有往来！")


func _at_desk() -> bool:
	return not has(MEMORIAL) or has(DISGUISED)


func _post() -> void:
	go("t4_switch" if has(DISGUISED) else "t4_post")


func _switch() -> void:
	ask("t4_post", "T4_S05", [
		["xiao_qi", "轻点驿舍门边的文书", "青州的印记。使者在内堂候传，文书就在眼前。"],
	], [["趁人不备，截下奏章", complete.bind(MEMORIAL, "收好刺史文书，去传舍后廊找萧七。")], ["先避一避", ""]])
	ask("t4_disguise", "T4_S05", [
		["xiao_qi", "看向公车门", "换一身行头，我便能扮成驿舍的传书人。"],
	], [["掩护萧七易容", complete.bind(DISGUISED, "趁巡卒走远，回公车门调包。")], ["再等一等", ""]])
	var switch_scene := _scene("t4_switch", "T4_S05", [
		["xiao_qi", "穿传书人衣裳·摊开两卷文书", "要留哪一份在案头？"],
	], {})
	pages.register_proof("t4_switch", switch_scene, ["ev_t4_memorial", "ev_t4_beihai"],
		{"ev_t4_beihai": _swap}, "", "t4_check_seal")
	ask("t4_check_seal", "T4_S05", [
		["xiao_qi", "一指青州印记", "这是刺史的恶状，刚从案头截下来的。再看一眼封缄。"],
	], [["重看两卷封缄", "t4_switch"], ["收好文书，等巡卒走远", ""]])
	say("t4_forest", "T4_S05", [
		["t4_wood", "松林间骤然勒马", "[EMOTE:!][SHAKE:M]有人调了章表！拦住那背弓的！", "distant_hoof"],
		["t4_archer", "与林昭背靠背·引弓", "[SHAKE:H]林兄，身后的追兵交给慈！", "", ARCHER_SHOT],
	], fight("t4_taishici_beihai", JOINED, "t4_archer_vow", {
		"guests": ["taishi_ci"], "retry": "t4_wood", "on_win": _join,
	}), {"encounter": "t4_taishici_beihai"})
	say("t4_archer_vow", "T4_S05", [
		["t4_archer", "重重抱拳", "太史子义平生最重信诺，诸位舍命助我成全大义，如今母亲已安顿妥当，子义愿执铁弓相随，替诸位清扫阵后一切暗箭宵小！"],
	], complete.bind("FLAG_T4_BEIHAI_SAFE", "太史慈持弓同行，传授猿臂贯日箭与连珠落雁矢。"))


func _swap() -> void:
	discover(SUBSTITUTED, "萧七　章表已经调过来了。太史慈在北郊松林接应，快走。")


## 只对本次调包的洛阳巡卒生效。受惊退开后，保留已截公文和已经换好的衣裳。
func spotted() -> bool:
	if place != "luoyang" or not has(READY) or has(SUBSTITUTED) or has("FLAG_T4_COUP") or sites.patrol_held():
		return false
	flow.sound("SFX_ALERT")
	var desk := sites.cell_for("t4_post")
	flow.relocate(Vector2i(desk.x - 1, grounds.post.end.y))
	sites.hold_patrol()
	flow.save()
	if has(DISGUISED):
		flow.bubble("萧七　这身行头没露馅。等巡卒走远再回案头。")
	elif has(MEMORIAL):
		flow.bubble("萧七　文书收好了。避开巡卒，来后廊找我。")
	else:
		flow.bubble("萧七　巡卒过来了。先退回墙后，等他们走远。")
	return true


func _join(_encounter: Dictionary) -> void:
	recruit("taishi_ci", ["sun_pierce_arrow", "twin_volley"])


func side_guide() -> Array:
	if has(JOINED) or has("FLAG_T4_COUP"):
		return []
	if not has(TAKEN):
		var guest := "太史慈" if has(MET) else "东莱弓手"
		return ["t4_taishi", "到北海州驿与%s交谈" % guest] if place == "beihai" else []
	if not has("CLUE_T4_BEIHAI"):
		return ["t4_petition", "核对北海郡署的章表"]
	if not has(READY):
		return ["t4_desk", "去驿道向北海书吏打听使者行踪"]
	if not has(MEMORIAL):
		return ["t4_post", "避开巡守，到公车门截下文书"]
	if not has(DISGUISED) and not has(SUBSTITUTED):
		return ["t4_mask", "在传舍后廊与萧七会合"]
	if not has(SUBSTITUTED):
		return ["t4_post", "与萧七避开巡守，回公车门调换章表"]
	return ["t4_wood", "往洛阳北郊松林与太史慈会合"]


func pending_matters(list: PackedStringArray) -> void:
	if has("FLAG_XUSHU_FREE") and not has(JOINED) and not has("FLAG_T4_COUP"):
		list.append("东莱太史慈" if has(MET) or has(TAKEN) else "北海来信")
