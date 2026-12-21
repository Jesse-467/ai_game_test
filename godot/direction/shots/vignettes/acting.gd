extends RefCounted
## 演员代号与各场通用的转身、靠近、行礼指令。只移动舞台上的临时演员。
const Timeline = preload("res://direction/timeline.gd")
const PLAYER := "player"
const SU := "su_qingyi"
const ZHAO := "zhao_yun"
const MO := "mo_heng"
const DIAN := "dian_wei"
const WU := "wu_pu"
const ZHOU := "zhou_cang"
const SHI := "shi_a_perm"
const XIAO := "xiao_qi"
const XU := "xu_shu"
const GAO := "gao_shun_ally"
const MASTER := "gu_chenzhou"
const LU := "t1_luzhi"
const CAO := "cao_cao_t2"
const SUN := "sun_jian_t3"
const XUN := "t2_xun_yu"
const GUO := "t2_guo_jia"
const AMU := "t2_amu"
const ARCHER := "taishi_ci"
const MAGISTRATE := "t4_intercede"
const MERCHANT := "inn_merchant"
const PEI := "pei_wujiu"
const SWORD_SPIRIT := "t6_sword_spirit"
const HAN_GUARD := "t6_huben_spirit"
const HAN_FILES := ["t6_han_puppet_1", "t6_han_puppet_2", "t6_han_puppet_3", "t6_han_puppet_4"]
const SHELTER_CHILD := "t6_little_girl"
const SHELTER_MOTHER := "t6_family"
const SHELTER_ELDER := "t6_elder"


## 最多走若干格，保留两人间距。只给临时演员下令，不移动真实玩家。
static func _approach(t: Timeline, actor: String, target: String, tiles: float,
		gap := 1.05, ms := 300, at := 0) -> void:
	t.face(at, actor, target)
	t.add(at, "actor_step", actor, {"toward": target, "tiles": tiles, "gap": gap, "durationMs": ms})


static func _exchange(t: Timeline, one: String, other: String) -> void:
	t.face(0, one, other)
	t.face(0, other, one)


static func _bow(t: Timeline, who: String, to: String, at := 65) -> void:
	t.face(0, who, to)
	t.kneel(at, who)
