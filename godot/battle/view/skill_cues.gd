extends RefCounted
## 招式起手与实际接触分开。命中声只在结算命中时触发，不拿动画末帧猜结果。
const MISSILES := [
	"mechanism_bolt", "hidden_poison_dart", "puppet_cannon", "ice_toad_snipe",
	"dispel_needle_wind", "sun_pierce_arrow", "twin_volley"
]
const RELEASE := {
	"basic_sword": "SFX_SWORD_DRAW", "basic_blade": "SFX_DASH", "basic_spear": "SFX_DASH",
	"basic_needle": "SFX_DASH", "pierce_cloud": "SFX_SWORD_DRAW", "changshan_spear": "SFX_DASH",
	"sweep_wind": "SFX_WIND", "acupoint_strike": "SFX_DASH", "knockback_palm": "SFX_DASH",
	"iron_bulwark": "SFX_FORMATION_ON", "snow_evade": "SFX_DASH", "mojia_aegis": "gate_chain",
	"dragon_counter": "SFX_FORMATION_ON", "split_mountain": "SFX_SWORD_DRAW",
	"yanzhao_t_sword": "SFX_SWORD_DRAW", "wangyue_cross": "SFX_SWORD_DRAW", "chunqiu_blade": "SFX_WIND",
	"enemy_talisman_slash": "SFX_WIND", "poison_talisman": "SFX_WIND", "boss_thunder_t": "SFX_WIND",
	"yellow_heaven_wrath": "SFX_WIND", "enemy_fire_oil": "SFX_DASH", "enemy_shield_slam": "SFX_DASH",
	"mengde_sword": "SFX_SWORD_DRAW", "weiwu_whip": "SFX_FORMATION_ON",
	"youxia_gale": "SFX_DASH", "polang_lunge": "SFX_DASH", "elai_shatter": "SFX_DASH",
	"halberd_cyclone": "slash", "iron_guardian": "SFX_CLASH", "tiger_roar": "forest_tiger",
	"tiger_pounce": "SFX_DASH", "dark_execution": "SFX_DASH",
	"dispel_break_qi": "SFX_SWORD_DRAW",
	"dispel_taixu": "SFX_SWORD_DRAW", "heifeng_cleave": "SFX_WIND",
	"iron_comrade": "SFX_CLASH", "tiger_flame_blade": "slash", "shadow_sword_step": "SFX_DASH",
	"venom_bloom": "SFX_WIND", "bazhen_sword": "SFX_FORMATION_ON",
	"yuanzhi_stratagem": "SFX_FORMATION_ON",
	"feigong_dome": "gate_chain", "duanhan_extinction": "SFX_SWORD_DRAW",
	"xianzhen_vow": "SFX_HEAVY_STOMP", "iron_pride": "slash", "xiaoyao_halberd": "SFX_DASH",
	"chitu_snow": "distant_hoof", "wushuang_halberd": "distant_hoof", "xiliang_blade": "slash",
	"jinfan_bell": "SFX_TOKEN_CLICK", "qitan_dragon_spear": "SFX_DASH",
	"xianzhen_unbroken": "SFX_CLASH", "guhong_jiuzhou": "SFX_SWORD_DRAW",
	"duanhan_final": "SFX_SWORD_DRAW", "xiliang_charge": "distant_hoof"
}
const CONTACT := {
	"basic_sword": "slash", "basic_blade": "slash", "dispel_break_qi": "slash",
	"dispel_taixu": "slash", "dispel_needle_wind": "slash", "hidden_poison_dart": "slash",
	"basic_spear": "slash", "pierce_cloud": "slash", "changshan_spear": "SFX_CLASH",
	"sweep_wind": "slash", "knockback_palm": "heavyHit", "mechanism_bolt": "SFX_CLASH",
	"split_mountain": "heavyHit", "yanzhao_t_sword": "SFX_CLASH", "wangyue_cross": "SFX_CLASH",
	"chunqiu_blade": "heavyHit", "enemy_talisman_slash": "slash", "enemy_fire_oil": "heavyHit",
	"enemy_shield_slam": "SFX_CLASH", "boss_thunder_t": "SFX_THUNDER", "yellow_heaven_wrath": "SFX_THUNDER",
	"mengde_sword": "slash", "youxia_gale": "slash", "polang_lunge": "slash",
	"elai_shatter": "SFX_CLASH", "halberd_cyclone": "heavyHit", "tiger_pounce": "heavyHit",
	"puppet_cannon": "SFX_CLASH", "dark_execution": "slash", "heifeng_cleave": "heavyHit",
	"tiger_flame_blade": "heavyHit", "ice_toad_snipe": "slash", "bazhen_sword": "slash",
	"sun_pierce_arrow": "heavyHit", "twin_volley": "slash", "duanhan_extinction": "SFX_CLASH",
	"iron_pride": "SFX_CLASH", "xiaoyao_halberd": "heavyHit", "chitu_snow": "heavyHit",
	"wushuang_halberd": "SFX_CLASH", "xiliang_blade": "heavyHit", "jinfan_bell": "slash",
	"qitan_dragon_spear": "SFX_CLASH", "guhong_jiuzhou": "SFX_FORMATION_ON",
	"duanhan_final": "heavyHit", "xiliang_charge": "SFX_HEAVY_STOMP"
}


## 同一拍只取一种主体接触声。部分命中时按命中或挡尽处理，全部闪开才响掠风。
## 同批上限两声。先保留破法、还魂等提示，再按实际接触与反应补足。
static func batch(events: Array[Dictionary], actor: Dictionary) -> PackedStringArray:
	var cues := PackedStringArray()
	var wound := ""
	var shield := false
	var avoided := false
	var answered := false
	var counter := false
	for event in events:
		match event.kind:
			"sound":
				_append(cues, event.text)
			"cast":
				_append(cues, _release(event.skill, actor.get("spriteStyle") == "beast"))
			"impact":
				if event.loss > 0:
					wound = event.skill
				shield = shield or event.absorbed > 0
			"reflect":
				answered = true
			"reaction":
				avoided = avoided or event.effect == "evade"
				answered = answered or event.effect == "interrupted"
				counter = counter or event.effect in ["return_spear", "return_sword"]
	if not wound.is_empty():
		_append(cues, CONTACT.get(wound, ""))
	elif shield:
		_append(cues, "SFX_CLASH")
	elif avoided and not counter:
		_append(cues, "SFX_DASH")
	if counter:
		_append(cues, "slash")
	if answered:
		_append(cues, "SFX_CLASH")
	return cues


static func _append(cues: PackedStringArray, cue: String) -> void:
	if cues.size() < 2 and not cue.is_empty() and cue not in cues:
		cues.append(cue)


static func _release(skill: Dictionary, beast: bool) -> String:
	if skill.id in MISSILES:
		return ""
	if beast and skill.id in ["basic_blade", "pierce_cloud"]:
		return "SFX_DASH"
	if RELEASE.has(skill.id):
		return RELEASE[skill.id]
	if skill.scaling.mode in ["reflect_stance", "ally_buff"]:
		return "SFX_FORMATION_ON"
	if skill.targetSide == "ally":
		return "heal"
	return "slash"
