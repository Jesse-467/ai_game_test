extends RefCounted
## 广宗大营及夜雾林地。文案自带的铜锣、断枝和哨声由对白层发出。

const Timeline = preload("res://direction/timeline.gd")
const ARRAY := ["zl_front", "zl_center", "zl_boss", "zl_bot_back", "zl_mid_front"]


static func record(t: Timeline, beat: Dictionary, flags: Dictionary) -> void:
	var key: String = beat.stage_key
	if key.begins_with("T1_S11.correct") or key.begins_with("T1_S21.correct"):
		_proof(t, key)
		return
	match key:
		"T1_S07.GUAN.1":
			t.face(0, "t1_liubei", "zhao_yun")
			t.kneel(150, "zhao_yun")
		"T1_S07.GUAN.2":
			t.kneel(14, "zhao_yun", false)
		"T1_S07.GUAN.4":
			t.hop(0, "zf_1")
			t.emote(12, "zf_1", "🍺")
			t.shake(183, "medium")
			t.burst(184, "zf_1", "dust")
			t.sound(184, "SFX_HEAVY_STOMP")
			t.face(204, "gy_1", "player")
			t.add(207, "prop", "gy_1", {"kind": "close", "durationMs": 310})
			t.ready_pose(513, "gy_1", "jade")
			t.hold(580)
		"T1_S08.GATE.0":
			t.pan(0, "center", 475)
			t.step(90, "yellow_gate_clerk", 0.6)
		"T1_S08.GATE.1":
			t.emote(0, "eunuch_guard", "💢")
			t.shake(20)
		"T1_S08.GATE.2":
			t.emote(0, "zhao_yun", "💢")
			t.step(35, "zhao_yun", 0.52)
			t.shake(130, "medium")
			t.step(132, "yellow_gate_clerk", 1.4, 440, "right")
			t.hold(480)
		"T1_S08.GATE.3":
			t.emote(0, "su_qingyi", "💡")
		"T1_S08.DRILL.0":
			t.formation(123, ["drill_1", "drill_3", "drill_2"], "gold")
			t.shake(184)
		"T1_S09.LU.1":
			t.kneel(0, "player")
		"T1_S09.LU.2":
			t.kneel(0, "player", false)
			t.shake(25, "medium")
			t.zoom(0, 1.13)
		"T1_S09.LU.5", "T1_S18.ALERT.0":
			t.dash(0, "report_scout", "report", 355, 3)
			t.kneel(333, "report_scout")
			t.shake(341)
			t.emote(343, "report_scout", "!")
			t.hold(484)
		"T1_S09.LU.6":
			t.ready_pose(0, "player")
			t.shake(100, "medium")
		"T1_S10.FIRE.0":
			t.pan(0, "center", 433)
			t.zoom(0, 1.11)
			t.emote(32, "s_dongming", "!")
		"T1_S10.FIRE.1":
			t.emote(0, "mo_heng", "💢")
			t.hop(0, "mo_heng", 10)
			t.shake(179, "medium")
			t.burst(180, "mo_heng", "dust")
		"T1_S10.FIRE.2":
			t.step(12, "player", 0.69)
			t.shake(140, "medium")
		"T1_S10.FIRE.4":
			t.emote(0, "s_dongming", "💦")
			t.step(85, "s_dongming", -0.46)
		"T1_S11.CLAIM_2.0", "T1_S11.CLAIM_3.0":
			t.emote(90, "s_dongming", "💦")
		"T1_S12.BATTLE.0":
			_breach(t)
		"T1_S12.BATTLE.1":
			t.dash(0, "mo_heng", "defend", 235, 7)
			t.add(185, "prop", "mo_heng", {"kind": "guard", "durationMs": 631})
			t.shake(209, "medium")
			t.sound(248, "SFX_CHEST_CLICK")
			t.hold(460)
		"T1_S15.COURIER.0":
			t.emote(0, "t1_courier", "!")
			t.step(16, "t1_courier", -0.5)
			t.dash(89, "escort_guard_1", "guard_top", 223)
			t.dash(128, "escort_guard_2", "guard_base", 194)
			t.ready_pose(317, "escort_guard_1")
			t.ready_pose(345, "escort_guard_2")
			t.hold(490)
		"T1_S15.COURIER.1":
			t.attack(0, "escort_dart", "parry", "arrow_volley", 615, "jade", {"deflect": true})
			t.ready_pose(98, "player")
			t.attack(257, "player", "parry", "slash_arc", 363, "white")
			t.spark(369, "parry", "gold")
			t.shake(369, "medium")
			t.sound(369, "SFX_CLASH")
			t.freeze(369, 79)
			t.hold(660)
		"T1_S16.ZHOU_RESCUE.0":
			_rescue(t)
		"T1_S16.ZHOU_RESCUE.1":
			t.emote(0, "mo_heng", "💦")
			t.kneel(69, "z_boss", false)
			t.face(85, "z_boss", "mo_heng")
			t.attack(142, "z_boss", "mo_heng", "slash_arc", 513, "white")
			t.flash(287, "white")
			t.shake(291, "heavy")
			t.burst(292, "z_boss", "leaves", 951)
			t.add(294, "ambience", "", {"kind": "leaves"})
			t.hold(716)
		"T1_S16.FRIENDLY.0":
			_clear_refugees(t)
			t.emote(0, "z_boss", "!")
			t.add(215, "prop", "z_boss", {"kind": "drop"})
			t.burst(332, "z_boss", "dust")
			t.shake(335, "medium")
			t.hop(481, "z_boss")
			t.hold(680)
		"T1_S16.HOSTILE.0":
			_clear_refugees(t)
			t.emote(0, "z_boss", "💢")
			t.ready_pose(87, "z_boss")
			t.flash(142, "red")
			t.shake(158, "heavy")
			t.hold(397)
		"T1_S16.ZHOU_REPORT.0":
			_clear_refugees(t)
			if not flags.get("FLAG_T0_SPARED_PEASANT", false):
				t.kneel(0, "z_boss")
		"T1_S16.ZHOU_REPORT.1":
			t.step(0, "player", 1.25)
			t.kneel(197, "z_boss", false)
		"T1_S18.ALERT.2":
			for id in ["player", "su_qingyi", "mo_heng", "zhao_yun"]:
				t.step(0, id, 0.5)
			t.shake(193, "medium")
		"T1_S20.BOSS.0":
			t.pan(0, "center", 620, Vector2(48, -2))
			t.add(0, "ambience", "", {"kind": "mist", "durationMs": 1810})
			t.formation(83, ARRAY, "gold", "seal", 1368)
			t.step(374, "zl_boss", 0.79, 458)
			t.hold(804)
		"T1_S20.BOSS.1":
			t.ready_pose(0, "player")
			t.shake(105)
		"T1_S20.BOSS.2":
			t.ready_pose(35, "zl_boss", "purple")
			t.shake(246, "medium")
			t.flash(250, "purple")
			t.sound(260, "SFX_THUNDER")
			t.hold(460)
		"T1_S20.BOSS.3":
			t.pan(0, "center", 410, Vector2(-31, -12))
			t.zoom(0, 1.12)
			t.attack(118, "zhao_yun", "zl_boss", "spear_thrust", 351, "ice", {"tiles": 0.11})
			t.shake(271, "medium")
			t.hold(481)
		"T1_S20.BOSS.4":
			t.face(0, "su_qingyi", "zl_center")
			t.ready_pose(71, "su_qingyi", "ice")
		"T1_S20.BOSS.5":
			_finale(t)
		"T1_S21.ARREST.0":
			t.kneel(0, "t1_priest")
			t.ready_pose(113, "player")
			t.pan(0, "center", 381)
		"T1_S22.DAWN.2":
			t.kneel(10, "player")
			t.kneel(85, "zhao_yun")
			t.kneel(126, "su_qingyi")


static func _proof(t: Timeline, key: String) -> void:
	var opponent := "s_dongming" if key.begins_with("T1_S11") else "t1_priest"
	t.face(0, "player", opponent)
	t.face(0, opponent, "player")
	t.step(0, "player", 0.5, 179)
	t.ready_pose(106, "player")
	t.emote(141, opponent, "💦")
	t.step(143, opponent, -0.5, 213)
	t.flash(142, "gold", 0.26)
	t.shake(145)
	t.add(142, "caption", "", {"text": ["证物破言", "再破谎供", "铁证如山"][int(key.right(1)) - 1]})
	t.hold(567)


static func _breach(t: Timeline) -> void:
	t.emote(0, "s_dongming", "💢")
	t.shake(142, "heavy")
	t.sound(207, "SFX_WOOD_BREAK")
	t.add(211, "toggle", "", {"key": "rail", "enabled": false})
	t.burst(212, "rail", "wood")
	t.dash(228, "s_1", "shield", 333, 5)
	t.show_actor(303, "s_2")
	t.show_actor(347, "s_3")
	t.burst(551, "shield", "dust")
	t.sound(551, "SFX_HEAVY_STOMP")
	t.shake(551, "heavy")
	t.attack(617, "s_2", "defend", "fire_pot", 680, "ember")
	t.burst(1120, "defend", "fire")
	t.flash(1124, "red", 0.33)
	t.hold(1293)


static func _rescue(t: Timeline) -> void:
	t.pan(0, "z_boss", 521)
	t.zoom(0, 1.12, 672)
	t.kneel(0, "z_boss", true, "crouch")
	t.add(348, "gesture", "z_boss", {"frame": 1, "durationMs": 340})
	t.add(620, "toggle", "", {"key": "rope", "enabled": false})
	t.add(720, "actor_step", "mother", {"target": "exit", "durationMs": 1012})
	t.add(814, "actor_step", "refugee", {"target": "exit", "durationMs": 921})
	t.add(886, "actor_step", "elder", {"target": "path", "durationMs": 1030})
	t.pan(1420, "center", 542)
	t.show_actor(1739, "mother", false)
	t.show_actor(1741, "refugee", false)
	t.show_actor(1920, "elder", false)
	t.hold(2000)


static func _clear_refugees(t: Timeline) -> void:
	t.add(0, "toggle", "", {"key": "rope", "enabled": false})
	for actor in ["mother", "elder", "refugee"]:
		t.show_actor(0, actor, false)
	t.face(0, "z_boss", "player")


static func _finale(t: Timeline) -> void:
	t.pan(0, "center", 375)
	t.shake(71, "medium")
	t.formation(89, ARRAY, "gold", "pillars", 1353)
	t.sound(117, "SFX_HEAVY_STOMP")
	t.flash(124, "gold", 0.36)
	t.attack(376, "zl_boss", "bolt", "thunder_pillar", 678, "purple", {"gold": true})
	t.burst(518, "bolt", "purple")
	t.shake(525, "heavy")
	t.flash(526, "purple", 0.43)
	t.freeze(531, 94)
	t.hold(1045)
