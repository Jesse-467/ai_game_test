@tool
extends RefCounted
## 角色身份与美术资源分开。同一人可历经外观变化，也可在战场、分镜和对话中共用立像。
const Riders = preload("res://art/bridge_riders.gd")
const Troops = preload("res://art/troops.gd")
const Actions = preload("res://art/action_frames.gd")
const Contacts = preload("res://art/foot_contacts.gd")
const LEGENDS := [
	"cao_cao_t2", "xu_fu_t2", "dian_wei", "wu_pu",
	"sun_jian_t3", "xiao_qi", "xu_shu", "taishi_ci",
	"gao_shun_ally", "gu_chenzhou", "t2_xun_yu", "t2_guo_jia",
	"t2_hua_tuo", "t2_bocai", "pei_wujiu", "t7_jiaxu_tea"
]
const WARLORDS := [
	"t2_judge", "t2_qiyue", "t3_wangku", "t3_zuofeng",
	"t3_hanzhong", "t4_gongshu", "t4_executioner", "t5_zhangliao",
	"t5_lubu", "t6_huaxiong", "t6_ganning", "t6_xuanzhen",
	"t6_sword_spirit", "t6_huben_spirit", "t7_fanchou", "iron_puppet"
]
const WITNESSES := [
	"t5_student_one", "t5_student_two", "t5_student_three", "t7_guest",
	"t7_cai_yong", "t7_wenji", "t4_wang_yue", "t3_huangfu",
	"t7_dong", "t5_li_ru", "wang_yun", "shadow_agent",
	"t3_yuepan", "t4_blind", "herb_picker", "medical_apprentice"
]
const SCHOLARS := [
	"t6_yuan_shao", "t6_zhang_miao", "t6_yuan_shu", "cao_exile",
	"t2_amu", "t2_zhou_sheng", "t2_chen_bo", "t2_steward",
	"t2_father", "t2_hunter", "t2_shopkeeper", "t3_scribe",
	"t3_zhang", "t4_intercede", "t4_desk", "t7_wang_yun"
]
const BEASTS := ["t2_tiger", "t2_wolf_1", "t2_wolf_2", "red_hare"]
const ALIASES := {
	"zhou_cang": "t1_zhoucang", "shi_a_perm": "shi_a", "t4_shia": "shi_a",
	"t2_messenger": "report_scout", "t2_farm_couple": "t2_father", "t4_hunter": "shadow_agent",
	"t2_cao_cao": "cao_cao_t2", "t2_xu_fu": "xu_fu_t2", "t2_dianwei": "dian_wei",
	"t2_iron_sword": "t2_qiyue", "t2_qi_yue": "t2_qiyue", "t2_drug_master": "t2_shopkeeper",
	"t2_hero_old": "gu_chenzhou", "t2_spy": "t2_amu",
	"t3_wang_ku": "t3_wangku", "t3_sunjian": "sun_jian_t3", "t3_sun_jian": "sun_jian_t3",
	"t3_han_zhong": "t3_hanzhong", "t3_yue_pan": "t3_yuepan",
	"t4_cai_yong": "t7_cai_yong", "t4_cai_girl": "t7_wenji", "t4_tutor": "t4_wang_yue",
	"t5_dong": "t7_dong", "t4_music_enemy": "shadow_agent", "t4_clinic_thief": "shadow_agent",
	"t7_guest_exit": "t7_guest", "t3_convoy": "t3_zuofeng", "t4_physician": "t1_medic",
	"t4_pei": "pei_wujiu", "t4_peiwujiu": "pei_wujiu", "t4_court_watch": "t2_guo_jia",
	"t5_gaoshun": "gao_shun_ally", "t6_gaoshun": "gao_shun_ally", "t6_gan_ning": "t6_ganning",
	"t6_sword_soul": "t6_sword_spirit", "t7_pei": "pei_wujiu", "t7_peiwujiu": "pei_wujiu",
	"t7_gate_final": "t7_fanchou", "jia_xu": "t7_jiaxu_tea", "hua_tuo": "t2_hua_tuo",
	"xun_yu": "t2_xun_yu", "guo_jia": "t2_guo_jia", "cao_cao": "cao_cao_t2",
	"sun_jian": "sun_jian_t3", "gao_shun": "gao_shun_ally", "lu_bu": "t5_lubu",
	"t3_envoy": "t3_zuofeng", "t3_zhou": "t1_zhoucang",
	"t4_shi_a": "shi_a", "t4_xiao_qi": "xiao_qi", "t4_chain": "xu_shu",
	"t5_cao": "cao_exile", "t5_feast": "cao_exile", "t5_envoy": "report_scout", "t5_pei": "pei_wujiu", "t5_greeting": "cao_exile",
	"t6_survivor": "t1_atie_home", "t7_gate_call": "eunuch_guard",
	"t7_boy": "t1_child"
}
## 各图集鞋底实测像素与重心。中轴为各行帧宽的比例，纵轴按分行裁切后取值。
const FEET := {
	"vanguard": [302,301,301,301,612,615,614,613,932,931,932,932,1246,1246,1246,1246],
	"vanguard_idle": [303,301,302,302,614,615,615,614,933,933,933,933,1246,1246,1246,1247],
	"columns": [317,316,317,317,623,622,623,623,934,934,934,934,1243,1242,1243,1243],
	"columns_idle": [318,319,319,318,625,625,625,625,935,935,935,935,1245,1245,1246,1246],
	"scholars": [314,312,314,311,622,620,621,619,927,926,926,926,1244,1244,1244,1244],
	"scholars_idle": [315,315,315,314,622,621,621,621,928,928,928,929,1246,1246,1246,1246],
	"witnesses": [303,303,303,303,617,617,617,617,934,934,931,931,1244,1243,1243,1243],
	"witnesses_idle": [305,305,305,305,618,618,618,618,935,934,932,932,1245,1245,1245,1245],
	"legends": [306,306,306,306,621,621,621,621,933,933,933,933,1247,1245,1247,1247],
	"legends_idle": [308,308,308,308,623,623,623,623,934,934,934,935,1248,1246,1248,1248],
	"warlords": [300,300,298,300,614,614,613,614,930,930,930,930,1246,1247,1250,1247],
	"warlords_idle": [302,302,302,302,615,615,615,615,931,931,931,931,1248,1247,1251,1248]
}
const AXES := {
	"vanguard": [0.43,0.47,0.45,0.49,0.49,0.49,0.48,0.5,0.48,0.5,0.53,0.45,0.5,0.43,0.46,0.49],
	"vanguard_idle": [0.43,0.48,0.46,0.5,0.49,0.51,0.49,0.52,0.53,0.51,0.54,0.46,0.5,0.44,0.5,0.51],
	"columns": [0.47,0.43,0.4,0.41,0.55,0.53,0.49,0.46,0.55,0.53,0.51,0.52,0.54,0.5,0.52,0.57],
	"columns_idle": [0.46,0.44,0.41,0.44,0.55,0.53,0.49,0.46,0.55,0.56,0.54,0.54,0.6,0.51,0.55,0.6],
	"scholars": [0.64,0.57,0.51,0.46,0.61,0.53,0.5,0.46,0.54,0.55,0.5,0.47,0.59,0.52,0.48,0.44],
	"scholars_idle": [0.68,0.57,0.54,0.46,0.61,0.54,0.51,0.48,0.55,0.55,0.52,0.48,0.59,0.57,0.49,0.46],
	"witnesses": [0.53,0.53,0.52,0.51,0.53,0.52,0.51,0.56,0.55,0.54,0.52,0.52,0.51,0.48,0.53,0.52],
	"witnesses_idle": [0.53,0.53,0.52,0.52,0.53,0.52,0.53,0.56,0.58,0.54,0.54,0.54,0.52,0.50,0.54,0.52],
	"legends": [0.59,0.59,0.52,0.53,0.57,0.57,0.53,0.52,0.58,0.57,0.53,0.55,0.58,0.54,0.54,0.54],
	"legends_idle": [0.59,0.59,0.52,0.54,0.60,0.57,0.55,0.54,0.60,0.58,0.55,0.56,0.66,0.60,0.56,0.56],
	"warlords": [0.55,0.51,0.49,0.47,0.56,0.52,0.47,0.47,0.56,0.56,0.52,0.46,0.56,0.51,0.51,0.47],
	"warlords_idle": [0.56,0.51,0.48,0.52,0.56,0.53,0.48,0.50,0.57,0.56,0.53,0.51,0.60,0.56,0.53,0.47]
}


static func identity(person: Dictionary) -> String:
	var id := String(person.get("id", ""))
	if id in ALIASES:
		return ALIASES[id]
	var soldier := Troops.identity(id)
	if not soldier.is_empty():
		return soldier
	if "_golem_" in id or "_puppet_" in id:
		return "iron_puppet"
	if id in LEGENDS or id in WARLORDS or id in WITNESSES or id in SCHOLARS or id in BEASTS:
		return id
	for key in ["skin", "artId"]:
		var skin := String(person.get(key, ""))
		if skin.is_valid_ascii_identifier() and skin != id:
			return ALIASES.get(skin, skin)
	return id


static func slot(id: String) -> Array:
	if id in LEGENDS:
		return ["legends", LEGENDS.find(id)]
	if id in WARLORDS:
		return ["warlords", WARLORDS.find(id)]
	if id in WITNESSES:
		return ["witnesses", WITNESSES.find(id)]
	if id in SCHOLARS:
		return ["scholars", SCHOLARS.find(id)]
	return Troops.slot(id)


static func pivot(id: String, frame: Texture2D, gesture: bool) -> Vector2:
	var origin := Vector2(0.5, 0.975)
	if not frame is AtlasTexture:
		return origin
	if frame.has_meta(Actions.PIVOT):
		return frame.get_meta(Actions.PIVOT)
	if id in BEASTS:
		var row := BEASTS.find(id)
		var contact: Array = [[0.889, 0.854, 0.889, 0.892], [0.895, 0.866, 0.895, 0.895],
			[0.891, 0.872, 0.891, 0.891], [0.927, 0.901, 0.933, 0.930]][row]
		var column := clampi(roundi((frame as AtlasTexture).region.position.x * 4.0 /
			(frame as AtlasTexture).atlas.get_width()), 0, 3)
		return Vector2(0.54, contact[column])
	var point := slot(id)
	if point.is_empty():
		origin.y = Contacts.read(frame, origin.y)
		return origin
	var atlas: String = point[0] + ("_idle" if gesture else "")
	var i: int = point[1]
	var rect := (frame as AtlasTexture).region
	return Vector2(AXES[atlas][i], (float(FEET[atlas][i]) - rect.position.y) / rect.size.y)
