extends "res://story/acts/section.gd"
## 关前酒肆可绕行。甘宁只应邀切磋，西行须到关门亲自确认。
const JOINED := "FLAG_T6_GANNING_BOND"
const MET := "FLAG_T6_GANNING_MET"
const DONE := "FLAG_T6_COMPLETED"


func install() -> void:
	point("t6_gan_ning", "", JOINED, "t6_gan")
	point("t6_west_gate", "FLAG_T6_RUINS_DONE", "", _at_gate)
	ask("t6_gan", "T6_S06", [
		["t6_gan", "腰悬银铃·双环短刀轻碰", "{fame}哈哈！俺自巴蜀游历中原，专挑天下狠角色切磋！铃声响处锦帆来——敢不敢接俺兴霸几招？！"],
	], [["举剑相邀，领教锦帆铃刀", _answer.bind(true)], ["他日再会", _answer.bind(false)]],
		{"encounter": "t6_ganning_cameo"}, _story)
	say("t6_gan_after", "T6_S06", [
		["t6_gan", "解下蜀锦银铃坠", "佩服！这铃坠和巴蜀信物一并交给你。往后若听见一样的铃声，便是甘兴霸来了！"],
	])
	ask("t6_depart_hangu", "T6_S06", [
		["protagonist", "西望群山", "过函谷关，便是关中。师父还在等我们。"],
	], [["整装西行", _depart], ["再走走附近的古道", ""]])


func _answer(accept: bool) -> void:
	mark(MET)
	if accept:
		# 交锋结束或撤阵时与战果同存，胜利之前不记下铃坠和交情。
		go(fight("t6_ganning_cameo", JOINED, "t6_gan_after"))
	else:
		flow.save()


func _at_gate() -> void:
	if has(DONE):
		flow.season_prompt()
	else:
		go("t6_depart_hangu")


func _depart() -> void:
	# 最后的离关决定只能在夜话结束后的函谷关作出，不能由营中早先的出发选择代办。
	if place != "hangu" or not has("FLAG_T6_RUINS_DONE"):
		flow.save()
		return
	finish(DONE)


func _story() -> Dictionary:
	return {"fame": "听说你们在陈留逼退了吕奉先？" if has("FLAG_T5_HEROIC") else "听说你们在断桥挡了吕奉先三回合？"}


func guide() -> Array:
	if has(DONE):
		return ["t6_west_gate", "沿西进官道回函谷关前，启程前往长安"]
	return ["t6_west_gate", "到函谷关前整装，准备西进长安"]


func pending_matters(list: PackedStringArray) -> void:
	if has(JOINED):
		return
	if has(MET):
		list.append("酒肆与甘宁切磋")
	else:
		list.append("官道酒肆的少年" if flow.seen("hangu", "t6_gan_ning") else "函谷关外见闻")
