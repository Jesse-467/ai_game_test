extends RefCounted
## 剧本只消费已发生的战斗事件。一场战斗一份记录，撤回再战时可重新触发。
## 不从战报的中文文本推断命中，不在台词回调中操作行动队列。

const Rules = preload("res://battle/rules.gd")

var _rules: Rules
var _seen: Dictionary = {}
var _ready: Array[Dictionary] = []
var _last_striker := ""
var _last_strike_round := 0
var _guarded := {}


func _init(rules: Rules) -> void:
	_rules = rules


func react(event: Dictionary) -> Array[Dictionary]:
	match _rules.encounter.id:
		"t1_changshan_raid":
			_bridge(event)
		"t1_camp_supply":
			_granary(event)
		"t1_boss_zhangliang":
			_east_camp(event)
		"t2_boss_bocai":
			_fire_camp(event)
		"t2_tiger_hunt":
			_ravine(event)
		"t2_herb_hoarder":
			_medicine_shop(event)
		"t2_boss_yingchuan":
			_shrine(event)
		"t5_boss_lubu_hold":
			_chenliu(event)
		"t7_boss_peiwujiu_final":
			if event.kind == "frenzy" and _first("last_sword"):
				_say("t7_peiwujiu", "九载宿怨，今日一剑了断！")
				_interrupt_warning("断汉绝命剑阵")
	var result := _ready
	_ready = []
	return result


func _say(id: String, text: String) -> void:
	var unit := _rules.field.by_id(id)
	if not unit.is_empty() and unit.hp > 0:
		_ready.append({"unit": unit, "text": text})


func _first(key: String) -> bool:
	if _seen.has(key):
		return false
	_seen[key] = true
	return true


func _bridge(event: Dictionary) -> void:
	if event.kind == "counter" and event.text == "zhao_yun" and _first("counter"):
		_say("zhao_yun", "破绽露出来了！接我一记回马枪！")
	if event.kind == "formation_loss" and event.side == "enemy" and _first("flanks"):
		_say("c_3", "该死，阵眼怎么散了！")
		if _rules.field.by_id("c_3").hp > 0:
			_say("protagonist", "阵脚已乱，拿主将！")
		else:
			_say("protagonist", "校尉已倒，守住桥头！")
	if event.kind == "wounded" and event.text == "c_3":
		var chief := _rules.field.by_id("c_3")
		var threshold: int = _rules.tactics.encounter_config.retreatBelowPct
		if chief.hp * 100 < chief.maxHp * threshold and _first("retreat"):
			_say("c_3", "点子扎手！撤回广宗报与人公将军！")


func _granary(event: Dictionary) -> void:
	if event.kind == "cast":
		var skill: Dictionary = event.skill
		if skill.id == "mojia_aegis" and _rules.active.id == "mo_heng" and _first("shield"):
			_say("mo_heng", "这玄甲盾可是老子拿命改的机括，硬吃他一刀试试！")
		elif skill.get("knockback", 0) and _rules.active.side == "player":
			var target := _rules.field.occupant("enemy", event.points[0])
			if target.get("id") == "s_1" and _first("immune"):
				_say("mo_heng", "早说了这铁王八推不动！换穿刺和破甲打！")
	if event.kind == "defeated" and event.text == "s_dongming":
		var left: bool = _rules.units.enemy.any(func(u): return u.hp > 0)
		_say("su_qingyi", "董明已擒，快拦下剩下的纵火贼！" if left else "赶在火势失控前全拿下了！")


func _east_camp(event: Dictionary) -> void:
	if event.kind == "opening":
		_say("zl_front", "哈哈！老子双脚扎根，推不动！")
		_say("mo_heng", "别硬推铁卫！穿透上路，先拿下放毒的大祭酒！")
	elif event.kind == "formation_loss" and event.side == "enemy" and _first("bagua"):
		_say("zl_boss", "奇门阵眼竟被生生拆穿？！")
		var zhang := _rules.field.by_id("zl_boss")
		if zhang.hp > 0:
			_say("protagonist", "趁机封住他的五雷蓄力！")
	elif event.kind == "frenzy":
		_say("zl_boss", "苍天已死，黄天当立！黄天雷狱阵！")
		var acupoints: bool = _rules.units.player.any(func(u):
			return u.hp > 0 and "acupoint_strike" in u.skills)
		_say("su_qingyi", "他要拼命了！快用点穴指封住这一击！" if acupoints else "他要拼命了！护住阵眼，提防雷狱！")


## 相继命中才是连击。一次招式命中多人只计一名出手者。
func _fire_camp(event: Dictionary) -> void:
	if event.kind == "cast" and _rules.active.id == "cao_cao_t2" and _first("mengde"):
		_say("cao_cao_t2", "哈哈！波才竖子，安知兵法诡道？随某踏破贼阵！")
	if event.kind != "impact" or _rules.active.side != "player":
		return
	var pair := ["cao_cao_t2", "zhao_yun"]
	if _last_strike_round == _rules.round_no and _last_striker != event.source:
		if _last_striker in pair and event.source in pair and _first("comrades"):
			_say("cao_cao_t2", "好一员白袍虎将！子龙若入曹某麾下，必为万人敌！")
			_say("zhao_yun", "曹将军谬赞，平贼安民乃分内之事！")
	_last_striker = event.source
	_last_strike_round = _rules.round_no


func _ravine(event: Dictionary) -> void:
	if event.kind == "defeated" and event.text == "t2_tiger" and _first("felled"):
		_say("mo_heng", "妈呀……这大汉拿八十斤铁戟追着老虎过山涧，真不是人啊！")
	if event.kind != "impact":
		return
	if event.skill == "tiger_pounce" and event.target == "dian_wei":
		if event.loss == 0 and event.absorbed > 0 and _first("pounce"):
			_say("dian_wei", "哈哈！好大的力气，比俺老家耕牛劲儿还足！")
	if event.source == "zhao_yun" and event.target == "t2_tiger":
		if _rules.field.skills[event.skill].weaponType == "spear" and _first("ribs"):
			_say("zhao_yun", "典兄好胆气！看我助你一枪！")


func _medicine_shop(event: Dictionary) -> void:
	if event.kind != "opening":
		return
	for id in ["mo_heng", "dian_wei"]:
		var unit := _rules.field.by_id(id)
		if unit.is_empty() or unit.hp <= 0 or unit.col != 0:
			return
	_say("dian_wei", "墨老哥你那盾挺结实啊，咱俩站一块儿他们砍得动吗？")
	_say("mo_heng", "少废话，替老子挡住左边那把毒匕首！")


func _knows(id: String) -> bool:
	for hero in _rules.units.player:
		if hero.hp > 0 and id in hero.skills:
			return true
	return false


func _shrine(event: Dictionary) -> void:
	if event.kind == "mirror" and event.text == "t2_golem_1" and _first("bell"):
		var line := "铁傀亮起反震壁了！别拿大招硬撞，先攻别处！"
		if _knows("dispel_break_qi"):
			line = "铁傀亮起反震壁了！先用散灵破势剑把反震扒掉再劈！"
		_say("mo_heng", line)
	elif event.kind == "formation_loss" and event.side == "enemy" and _first("seven"):
		_say("t2_judge", "竟能正面拆穿南宗玄铁傀？！")
	elif event.kind == "frenzy" and event.text == "t2_judge" and _first("last"):
		_say("t2_judge", "浩然守元，绝命一刺！")
		_interrupt_warning("暗司绝命刺")


func _interrupt_warning(technique: String) -> void:
	var line := "当心%s！护住受伤的同伴！" % technique
	if _knows("acupoint_strike"):
		line = "瞧准他蓄力的时机，用点穴指打断%s！" % technique
	var sister := _rules.field.by_id("su_qingyi")
	_say("su_qingyi" if sister.get("hp", 0) > 0 else "protagonist", line)


func _chenliu(event: Dictionary) -> void:
	if event.kind != "impact" or event.skill != "wushuang_halberd":
		return
	if event.target not in ["dian_wei", "zhao_yun"]:
		return
	if _rules.field.by_id(event.target).get("hp", 0) > 0:
		_guarded[event.target] = true
	if _guarded.size() == 2 and _first("stand"):
		_say("t5_lubu", "哦？这世上竟有草莽能正面接我一戟不退半步？！")
