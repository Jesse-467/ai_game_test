extends MarginContainer
## 结算仅展示战果。确认后由剧情模块发放奖励、写入事件和存档。

const Ink = preload("res://ui/ink.gd")
const Style = preload("res://battle/view/command_style.gd")
const Paint = preload("res://battle/view/paint.gd")
const Rules = preload("res://battle/rules.gd")
const SkillCard = preload("res://battle/view/skill_card.gd")

const Entries = preload("res://battle/view/entry_list.gd")
const Rewards = preload("res://story/rewards.gd")
## 剧情有四场先招募、再入账。其他来客和稍后才加入的同伴不显示本次永久成长。
const JOINS_AT_SETTLEMENT := {
	"t1_changshan_raid": "zhao_yun", "t1_camp_supply": "mo_heng",
	"t2_tiger_hunt": "dian_wei", "t4_taishici_beihai": "taishi_ci"
}

signal confirmed
signal record_requested

@onready var _entries: Entries = %Entries
@onready var _scroll: ScrollContainer = %Scroll
@onready var _confirm: Button = %Confirm
var _host
var _rules: Rules
var _growth: Array
var _gamepad := false
var _destination := ""
var _rewards: Array = []


func setup(host, battle_rules: Rules) -> void:
	_host = host
	_rules = battle_rules
	_growth = _rules.growth_report()
	%Page.add_theme_stylebox_override("panel", Style.paper(0.80, 26))
	var accent := Ink.GOLD if _rules.victory else Ink.RED
	Style.headline(%Caption, _host.heading_font, accent)
	Style.bind_action(%ViewRecord, record_requested.emit)
	Style.bind_action(_confirm, confirmed.emit, true)
	%Place.text = "%s   ·   %d 回合" % [_rules.encounter.title, _rules.round_no]
	%Summary.add_theme_color_override("font_color", Ink.GOLD)
	%Practice.add_theme_color_override("font_color", Ink.JADE)
	if _rules.victory:
		_won()
	else:
		%Caption.text = "惜败撤退"
		_advice()
	_destination = _confirm.text
	set_gamepad(_gamepad)


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	%ViewRecord.text = "战报   [Y]" if enabled else "战报   [L]"
	if not _destination.is_empty():
		_confirm.text = _destination + ("  [A]" if enabled else "")


func _won() -> void:
	var fight := _rules.encounter
	if fight.get("heroic", false):
		%Caption.text = "敢撼温侯"
	elif fight.get("held", false):
		%Caption.text = "坚守告捷"
	else:
		%Caption.text = "大获全胜"
	var loot: Dictionary = fight.rewards
	var amounts := PackedStringArray()
	var exp_gain := Rewards.battle_exp(_host.state, loot)
	if exp_gain:
		amounts.append("修为 ＋%d" % exp_gain)
	if loot.get("silver", 0):
		amounts.append("银钱 ＋%d" % loot.silver)
	amounts.append("出战羁绊 ＋3")
	%Summary.text = "　　　".join(amounts)
	_collect_rewards()
	for row in _rewards:
		var suffix := "" if row[2].is_empty() else "    ·    " + str(row[2])
		_entries.next().line(row[0], str(row[1]) + suffix, row[3])
	if fight.id == "t2_side_broken_sword":
		var prior := clampi(_host.state.skillLevels.get("dispel_break_qi", 1), 1, SkillCard.RANKS.size())
		var note := "齐岳将传授《散灵破势剑》第二重心诀。"
		if prior >= 2:
			note = "《散灵破势剑》已练至%s，齐岳另有破法要诀相授。" % SkillCard.RANKS[prior - 1]
		_entries.next().line("传剑", note, Ink.JADE)
	elif fight.has("questNote"):
		_entries.next().line("因缘", fight.questNote, Ink.JADE)
	if fight.get("heroic", false):
		_entries.next().line("威名", "温侯折戟退去，另得修为 %d，已计入战果。" % fight.heroicGoal.rewards.exp, Ink.GOLD)
	elif fight.get("held", false):
		var note := "桥头已守满三轮。护着同伴过桥，准备脱身。" if fight.has("heroicGoal") else "最后一批百姓平安入山。"
		_entries.next().line("断后", note, Ink.GOLD)
	elif fight.get("leaderDefeated", false):
		_entries.next().line("守城", "%s兵败，凉州军马撤出朱雀门。" % _rules.tactics.defeat_target, Ink.GOLD)
	_growth_text()


func _growth_text() -> void:
	var progress := PackedStringArray()
	for g in _growth:
		if _host.member(g.charId).is_empty() and JOINS_AT_SETTLEMENT.get(_rules.encounter.id) != g.charId:
			continue
		progress.append("%s %s +1" % [g.charName, g.label])
	%Growth.text = "   ·   ".join(progress) if not progress.is_empty() else "并肩一战，情谊愈深"


func _collect_rewards() -> void:
	var r: Dictionary = _rules.encounter.get("rewards", {})
	if r.has("unlockSkill"):
		var sk: Dictionary = _host.db.SKILLS[r.unlockSkill]
		_rewards.append(["领悟武学", sk.name, Paint.clean(sk.scalingTag), Paint.TIERS[sk.tier]])
	if r.has("unlockFormation"):
		var form := _rules.field.formation_by_id(r.unlockFormation)
		_rewards.append(["习得阵法", form.name, "", Ink.GOLD])
	if r.has("unlockNeigong"):
		_rewards.append(["修习内功", _host.db.NEIGONG[r.unlockNeigong].name, "", Ink.JADE])
	if r.has("dropEquip"):
		_rewards.append(["缴获装备", _host.db.EQUIPMENT[r.dropEquip].name, "", Ink.BLUE])
	match _rules.encounter.id:
		"t0_daoist_duel":
			_rewards.append(["破阵心得", "林昭阵法 +6", "苏清漪毒术 +9", Ink.JADE])
		"t0_ambush":
			_rewards.append(["暗桩遗物", "蒙汗迷神散", "一份", Ink.JADE])
		"t0_horse_thief":
			_rewards.append(["牵回坐骑", "青骢马", "交还客栈掌柜领谢礼", Ink.JADE])
		"t1_road_scouts":
			_rewards.append(["乡勇信物", "真定巡夜木牌", "到西村口出示", Ink.JADE])
		"t1_changshan_bandits":
			_rewards.append(["追回春麦", "村中麦种", "审问地痞查清来由", Ink.JADE])
		"t1_camp_drill":
			if not _host.state.worldFlags.get("FLAG_T1_DRILL_WON", false):
				_rewards.append(["习得心得", "北军破甲心得", "林昭阵法 +2", Ink.JADE])
		"t1_camp_supply":
			var gain := "工坊旧谊 · 羁绊 +5" if _host.state.worldFlags.get("CLUE_MOHENG_CRAFT_KNOWN", false) else ""
			_rewards.append(["侠客同行", "墨衡", gain, Ink.JADE])
		"t1_zuofeng_escort":
			_rewards.append(["截获密信", "油布信筒", "查验信中隐字", Ink.JADE])
			_rewards.append(["暗卫遗物", "软筋散气粉", "一份", Ink.JADE])
		"t1_night_scout":
			if _rules.tactics.alarm_raised:
				_rewards.append(["营前巡哨", "警锣已响", "仍可潜入营中破阵", Ink.RED])
			else:
				_rewards.append(["营前巡哨", "及时拦截", "未惊动大营", Ink.JADE])
		"t1_boss_zhangliang":
			for entry in _rewards:
				entry[2] = "向卢植复命后领取"


func _advice() -> void:
	var tips := [
		["精进", "可在武学行囊里提升外功重数、打通经脉或换上护甲。"],
		["布阵", "战前一键入阵可让体质高者领前，先破敌人的阵眼。"],
		["应变", "稳如山岳者难以击退，可用穿透、破甲或毒术破局。"]
	]
	var guidance := "胜败乃兵家常事，且回营稍作休整。"
	match _rules.encounter.id:
		"t0_ambush":
			guidance = "先退回客栈大堂，重整旗鼓。"
			tips[0] = ["暗察", "西桌布商递来的酒有异样，留心酒盏，暗中验毒。"]
			if _host.state.worldFlags.get("FLAG_T0_SPOTTED_POISON", false):
				tips[0] = ["抢先", "再去西桌佯饮，趁首轮敌阵未成先拿下一名暗桩。"]
			elif _host.state.worldFlags.get("FLAG_T0_REFUSED_WINE", false):
				tips[0] = ["识破", "婉拒能避开药性。验明有毒再佯装饮下，便能抢占先手。"]
		"t1_boss_zhangliang":
			guidance = "且退回雾脊，寻机破阵。"
			tips = [
				["西坡", "熄灭引雷灯，可让张梁雷法迟发，威力大减。"],
				["风口", "中和毒香炉可驱散毒雾，护住整支队伍。"],
				["东崖", "斩断黄巾帅旗，敌军士气涣散，我方真气充盈。"]
			]
			var flags: Dictionary = _host.state.worldFlags
			if flags.get("FLAG_T1_SABOTAGE_LAMP", false):
				tips[0] = ["灯灭", "雷法已削弱。留气点穴，张梁第三轮起便会蓄势。"]
			if flags.get("FLAG_T1_SABOTAGE_INCENSE", false):
				tips[1] = ["烟散", "前两轮毒发伤害减半，后续可用清心回春诀驱毒。"]
			if flags.get("FLAG_T1_SABOTAGE_FLAG", false):
				tips[2] = ["旗落", "敌军前两轮外防降低，趁势击破上路或下路的阵眼。"]
		"t1_guanyu_spar", "t3_sunjian_spar", "t4_shia_duel", "t6_ganning_cameo":
			guidance = "点到为止，整备妥当后再请教。"
	%Summary.text = guidance
	%Practice.text = "休 整 再 战"
	%Growth.text = Paint.clean(_rules.encounter.subtitle)
	_confirm.text = "撤回休整"
	if _rules.encounter.id == "t0_ambush":
		_confirm.text = "退回客栈"
	elif _rules.encounter.id == "t1_boss_zhangliang":
		_confirm.text = "退守雾脊"
	var recon: Dictionary = _rules.encounter.get("recon", {})
	if recon.has("advice"):
		_route_tips(recon, tips)
	else:
		for tip in tips:
			_entries.next().line(tip[0], tip[1])


func _route_tips(recon: Dictionary, fallback: Array) -> void:
	var adv: Array = recon.advice
	_confirm.text = "退回" + str(adv[0])
	%Summary.text = adv[1]
	for i in 3:
		var active: bool = i < recon.flags.size() and recon.flags[i] in _rules.encounter.reconOptions
		if i < recon.flags.size() and (not active or _host.state.worldFlags.get(recon.flags[i], false)):
			_entries.next().line(fallback[i][0], fallback[i][1], Ink.TEXT)
		else:
			_entries.next().line("对策", adv[i + 2], Ink.JADE)


func note_retained(names: PackedStringArray) -> void:
	if not names.is_empty():
		_entries.next().line("战备", "、".join(names) + "仍可留待下次交锋。", Ink.JADE)


func on_key(key: Key) -> void:
	if key in [KEY_ENTER, KEY_KP_ENTER]:
		confirmed.emit()
	else:
		Paint.scroll(_scroll.get_v_scroll_bar(), key)


func _draw() -> void:
	Style.wash(self, Rect2(Vector2.ZERO, size), Color("05151b24"), Color("05151b75"))
