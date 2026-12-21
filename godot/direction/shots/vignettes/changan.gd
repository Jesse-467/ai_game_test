extends "res://direction/shots/vignettes/acting.gd"
## 长安与郿坞 · 救师、父女送行与孤灯。

static func record(t: Timeline, key: String, actors: Array[String], flags: Dictionary) -> void:
	match key:
		"T7_PLAN.0":
			_exchange(t, "t7_wang_yun", PLAYER)
			t.face(0, XIAO, "t7_wang_yun")
		"T7_PLAN.1":
			_exchange(t, XIAO, PLAYER)
		"T7_WARY.0", "T7_JIA.0":
			_exchange(t, "t7_jiaxu_tea", PLAYER)
			t.pan(0, "center", 450)
		"T7_GUEST.0":
			_exchange(t, "t7_guest", PLAYER)
		"T7_GUEST_EXIT.0":
			_approach(t, "t7_guest", PLAYER, 0.52, 1.1, 295)
			t.face(0, PLAYER, "t7_guest")
		"T7_DARKNESS.0":
			_exchange(t, PLAYER, XIAO)
		"T7_CROSSBOW.0", "T7_STOP_BOLTS.0":
			t.kneel(0, MO, true, "crouch")
			t.face(0, PLAYER, MO)
			if key == "T7_STOP_BOLTS.0":
				_approach(t, PLAYER, MO, 0.46, 1.05, 255)
		"T7_VAULT.0":
			t.kneel(0, WU, true, "crouch")
		"T7_CELLDOOR.0":
			_exchange(t, SU, PLAYER)
		"T7_WORKERS.0":
			t.kneel(0, "t7_workers", true, "crouch")
			t.face(0, XIAO, "t7_workers")
		"T7_LAST_WORDS.0":
			t.kneel(0, PEI, true, "crouch")
			t.face(0, SU, PEI)
			t.face(0, MO, PEI)
			if MASTER in actors:
				t.kneel(0, MASTER, true, "crouch")
				t.face(0, MASTER, PEI)
				t.face(0, PEI, MASTER)
			t.pan(45, PEI, 510)
		"T7_LAST_WORDS.1":
			t.pan(0, "center", 356)
			_exchange(t, MO, PLAYER)
			if MASTER in actors:
				t.face(0, SU, MASTER)
				t.face(105, MO, MASTER)
		"T7_RESCUE_MASTER.0":
			t.kneel(0, MASTER, true, "crouch")
			t.kneel(42, PLAYER)
			t.face(0, MO, MASTER)
			t.face(0, SU, MASTER)
		"T7_EMBRACE.0":
			_break_chain(t)
		"T7_EMBRACE.1":
			t.kneel(0, MO, false)
			t.face(0, MASTER, PLAYER)
			t.pan(35, MASTER, 475)
		"T7_EMBRACE.2":
			_bow(t, PLAYER, MASTER)
			if flags.get("CLUE_T4_TOME", false):
				t.add(93, "prop", PLAYER, {"kind": "scroll", "target": MASTER, "durationMs": 421})
		"T7_EMBRACE.3":
			t.kneel(0, PLAYER, false)
			t.pan(0, "center", 410)
		"T7_REVOLUTION.0":
			_exchange(t, "t7_announcer", PLAYER)
			t.add(50, "gesture", "t7_announcer", {"frame": 0, "durationMs": 325})
		"T7_REVOLUTION.1":
			t.pan(0, PLAYER, 320)
		"T7_PLEA.0":
			_bow(t, "t7_wenji", PLAYER)
		"T7_PLEA.1":
			t.face(0, SU, "t7_wenji")
		"T7_PLEA.2":
			_approach(t, SU, "t7_wenji", 0.55, 0.98)
			t.kneel(165, "t7_wenji", false)
		"T7_AGREE.0":
			_approach(t, PLAYER, "t7_wenji", 0.4)
		"T7_DECLINE.0":
			t.face(0, SU, "t7_wenji")
			t.face(0, PLAYER, SHI)
		"T7_MENTOR.0":
			_exchange(t, MASTER, PLAYER)
		"T7_DEFENDERS.0":
			_exchange(t, PLAYER, XU)
			t.kneel(68, XU, true, "crouch")
		"T7_PRISON_CLOTHES.0":
			_exchange(t, XIAO, PLAYER)
			t.kneel(60, XIAO, true, "crouch")
		"T7_SUBSTITUTE.0":
			# 此时玩家尚未确认交衣，只有萧七俯身示意铺位。
			_approach(t, XIAO, PLAYER, 0.41, 1.12, 216)
			t.kneel(219, XIAO, true, "crouch")
		"T7_MANUSCRIPT.0":
			t.kneel(0, "t7_cai_yong", true, "crouch")
		"T7_MANUSCRIPT.1":
			_approach(t, PLAYER, "t7_cai_yong", 0.6, 0.98)
			t.kneel(160, "t7_cai_yong", false)
		"T7_SEND.0":
			_approach(t, "t7_wenji", "t7_cai_yong", 0.58, 0.92)
		"T7_SEND.1":
			_bow(t, "t7_cai_yong", PLAYER)
			t.kneel(155, PLAYER)
		_:
			_gate(t, key)


## 和实景铁链同拍。手铐松脱前师父仍伏在石台，之后两名弟子先后近身。
static func _break_chain(t: Timeline) -> void:
	t.kneel(0, MASTER, true, "crouch")
	t.kneel(0, PLAYER)
	t.face(0, MO, MASTER)
	t.face(0, SU, MASTER)
	t.add(0, "gesture", MO, {"frame": 1, "durationMs": 246})
	t.kneel(248, MO, true, "crouch")
	t.face(325, MASTER, SU)
	t.kneel(428, MASTER, false)
	_approach(t, SU, MASTER, 0.94, 0.87, 351, 340)
	_approach(t, PLAYER, MASTER, 0.8, 0.95, 365, 443)
	t.hold(826)


static func _gate(t: Timeline, key: String) -> void:
	match key:
		"T7_CALL.0":
			_approach(t, "t7_gate_call", PLAYER, 0.82, 1.15, 244)
		"T7_CALL.1":
			_exchange(t, SHI, PLAYER)
		"T7_CALL.2":
			t.hop(0, "t7_boy", 4)
			t.face(0, MASTER, "t7_boy")
		"T7_CALL.3":
			_approach(t, MASTER, "t7_boy", 0.62, 0.98, 245)
		"T7_CALL.4":
			t.add(40, "gesture", PLAYER, {"frame": 0, "durationMs": 520})
		"T7_REPLY.0":
			# 勒马后等双脚落地才按刀跪下，不能让步行动画中途替换骑者。
			t.face(0, "t7_ironguard", GAO)
			t.face(0, MASTER, GAO)
			t.face(668, GAO, PLAYER)
			t.kneel(690, GAO)
		"T7_REPLY.1":
			t.kneel(0, GAO, false)
			t.face(10, MASTER, GAO)
		"T7_REPLY.2":
			t.burst(62, "t7_ironguard", "dust", 335)
		"T7_DAWN.0":
			_last_standard(t)
		"T7_DAWN.1":
			t.pan(0, "center", 600)
		"T7_PATH_GUHONG.0", "T7_PATH_QUNXIONG.0", "T7_PATH_CANYANG.0":
			# 留给玩家决定去路。此处不预演告别或归隐。
			t.face(0, SU, MASTER)
			_exchange(t, PLAYER, MASTER)


## 已胜出才进入这一拍。旗位由导演就地选出，剑势与倒旗共用同一落点。
static func _last_standard(t: Timeline) -> void:
	t.add(0, "toggle", "", {"key": "standard", "enabled": true})
	t.face(0, PLAYER, "standard")
	t.face(0, SU, "standard")
	t.attack(108, PLAYER, "standard", "slash_arc", 360, "gold")
	t.add(300, "toggle", "", {"key": "standard", "enabled": false})
	t.add(300, "prop", "standard", {"kind": "fallen_standard", "target": "standard", "durationMs": 470})
	t.face(655, SU, PLAYER)
	t.face(710, PLAYER, SU)
