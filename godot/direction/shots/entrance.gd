extends RefCounted
## 进战总长 570 毫秒表演时间 + 80 毫秒碰撞停顿。
## 直到墨幕完全覆盖才移交给战斗。开战回调由导演持有，分镜只发画面命令。

const Late = preload("res://direction/shots/late.gd")
const Engagements = preload("res://direction/engagements.gd")
const Timeline = preload("res://direction/timeline.gd")
const Campus = preload("res://direction/shots/camp.gd")
const WIPE_START := 230.0
const WIPE_LENGTH := 340.0
const IMPACT := 192
const END := WIPE_START + WIPE_LENGTH


static func record(t: Timeline, encounter: String, flags: Dictionary) -> String:
	var color := "gold"
	var contact := "center"
	t.shake(0, "medium")
	match encounter:
		"t0_horse_thief":
			t.attack(12, "horse_thief_1", "player", "slash_arc", 320)
			contact = "clash"
		"t0_daoist_duel":
			t.hop(0, "daoist_wanderer")
			t.formation(8, ["ring_a", "daoist_wanderer", "ring_b"], "jade", "taiji", 449)
			t.shake(125)
			t.flash(132, "gold", 0.2)
		"t0_ambush":
			if flags.get("FLAG_T0_SPOTTED_POISON", false):
				t.attack(0, "player", "ambush_scout", "slash_arc", 321, "gold")
				t.attack(24, "su_qingyi", "e_bandit_1", "slash_arc", 305, "jade")
				contact = "ambush_scout"
			else:
				color = "red"
				t.attack(0, "e_scout_1", "player", "slash_arc", 330, "red")
				contact = "player"
		"t0_boss":
			t.attack(0, "shi_a", "bolt", "slash_arc", 347, "ice")
			t.attack(31, "e_boss_xuanfu", "bolt", "thunder_pillar", 418, "purple")
			color = "purple"
			contact = "bolt"
		"t1_road_scouts":
			t.attack(0, "road_scout_2", "player", "slash_arc", 344, "white")
			t.ready_pose(65, "player")
			contact = "player"
		"t1_changshan_raid":
			t.attack(7, "zhao_yun", "advance", "spear_thrust", 323, "ice")
			t.attack(10, "player", "c_3", "slash_arc", 327, "white")
			t.attack(0, "c_3", "player", "slash_arc", 356, "gold")
			t.ready_pose(10, "su_qingyi")
			contact = "advance"
		"t1_changshan_bandits":
			t.attack(0, "zhang_mazi", "player", "slash_arc", 333, "red")
			t.ready_pose(56, "player")
			color = "red"
		"t1_guanyu_spar":
			t.attack(0, "gy_1", "player", "slash_arc", 375, "jade")
			t.attack(30, "zf_1", "player", "spear_thrust", 327, "white")
		"t1_camp_drill":
			t.attack(7, "drill_3", "player", "spear_thrust", 385, "ice")
			t.ready_pose(2, "zhao_yun")
		"t1_camp_supply":
			t.attack(0, "mo_heng", "s_1", "arrow_volley", 320, "gold")
			t.burst(110, "defend", "fire")
			t.burst(168, "s_1", "fire")
			contact = "s_1"
			color = "ember"
		"t1_zuofeng_escort":
			t.attack(0, "escort_dart", "parry", "arrow_volley", 320, "jade", {"deflect": true})
			t.attack(36, "player", "parry", "slash_arc", 356, "white")
			contact = "parry"
		"t1_zhoucang_spar":
			if flags.get("FLAG_T0_SPARED_PEASANT", false):
				t.attack(0, "z_boss", "player", "slash_arc", 357, "white")
			else:
				t.attack(0, "z_boss", "player", "slash_arc", 315, "red")
				t.burst(129, "z_boss", "leaves", 455)
				color = "red"
			t.ready_pose(34, "player")
		"t1_night_scout":
			t.pan(0, "center", 187)
			t.emote(0, "night_watch_1", "!")
			t.emote(0, "night_watch_2", "!")
			t.attack(38, "night_watch_1", "player", "slash_arc", 269, "red")
			color = "red"
		"t1_boss_zhangliang":
			t.formation(0, Campus.ARRAY, "gold", "pillars", 452)
			t.attack(20, "zl_boss", "bolt", "thunder_pillar", 437, "purple", {"gold": true})
			color = "purple"
			contact = "bolt"
		_:
			if Engagements.has(encounter):
				color = Late.engage(t, encounter)
			else:
				t.attack(12, "player", "center", "slash_arc", 349)
	t.spark(IMPACT, contact, "gold")
	t.sound(IMPACT, "SFX_CLASH")
	t.flash(IMPACT, color)
	t.shake(IMPACT, "heavy")
	t.freeze(IMPACT)
	t.hold(END)
	return color
