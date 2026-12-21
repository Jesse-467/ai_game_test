extends RefCounted

const Timeline = preload("res://direction/timeline.gd")


static func record(t: Timeline, beat: Dictionary) -> void:
	match beat.stage_key:
		"T1_S00.SCOUTS.0":
			t.pan(0, "center", 365)
			t.add(0, "actor_step", "t1_child", {"target": "fall", "durationMs": 484})
			t.add(0, "gesture", "t1_child", {"frame": 0, "durationMs": 460})
			t.hop(313, "t1_child", 7)
			t.kneel(461, "t1_child", true, "crouch")
			t.emote(470, "t1_child", "💦")
			t.burst(471, "fall", "dust")
			t.shake(471)
			t.hold(610)
		"T1_S00.SCOUTS.1":
			for pair in [["road_scout_1", "upper"], ["road_scout_2", "lead"], ["road_scout_3", "lower"]]:
				t.add(0, "actor_step", pair[0], {"target": pair[1], "durationMs": 360})
				t.emote(260, pair[0], "!")
				t.ready_pose(303, pair[0])
			t.hold(455)
		"T1_S00.SCOUTS.2":
			t.dash(0, "player", "guard")
			t.dash(57, "su_qingyi", "help", 250, 9)
			t.ready_pose(203, "player")
			t.shake(224, "medium")
			t.hold(381)
		"T1_S01.GATE.0":
			t.emote(0, "t1_tiezhu", "!")
			t.step(0, "t1_tiezhu", 0.5)
			t.ready_pose(104, "t1_tiezhu")
			t.shake(136)
			for villager in ["villager_a", "villager_b", "villager_c"]:
				t.step(141, villager, -0.6)
			t.hold(408)
		"T1_S01.GATE_OPEN.0":
			t.emote(0, "t1_tiezhu", "💡" if beat.get("branch", "") == "token" else "💦")
			t.add(64, "prop", "gate", {"kind": "open", "durationMs": 476})
			t.step(105, "t1_tiezhu", 1.0, 321, "up")
			t.sound(126, "SFX_CHEST_CLICK")
			t.hold(548)
		"T1_S02.BRIDGE.0":
			t.pan(0, "center", 560, Vector2(42, 0))
			t.add(0, "ambience", "", {"kind": "petals", "durationMs": 2222})
			t.add(54, "actor_step", "xiaohu", {"target": "retreat", "durationMs": 997})
			t.ready_pose(230, "zhao_yun", "ice")
			t.step(484, "c_3", 0.5, 403)
			t.hold(856)
		"T1_S02.BRIDGE.1":
			t.zoom(0, 1.12)
			t.pan(0, "center", 350)
			t.attack(115, "zhao_yun", "c_3", "spear_thrust", 370, "ice", {"tiles": 0.1})
			t.spark(218, "zhao_yun", "white")
			t.shake(219, "medium")
			t.shake(727, "medium")
			t.hold(900)
		"T1_S02.BRIDGE.2":
			_parry(t)
		"T1_S02.BRIDGE.3":
			t.pan(0, "center", 357)
			t.add(0, "ambience", "", {"kind": "petals", "durationMs": 924})
			t.hold(235)
		"T1_S02.BRIDGE.4":
			t.ready_pose(0, "player")
			t.emote(97, "zhao_yun", "!")
		"T1_S02.BRIDGE.5":
			t.attack(0, "zhao_yun", "c_3", "spear_thrust", 426, "ice", {"flowers": true})
			t.shake(118)
			t.hold(445)
		"T1_S05.TEMPLE.0":
			t.add(0, "prop", "zhang_mazi", {"kind": "grain", "target": "pack", "durationMs": 379})
			t.add(0, "gesture", "zhang_mazi", {"frame": 0, "durationMs": 178})
			t.hop(0, "zhang_mazi", 10)
			t.emote(0, "zhang_mazi", "💦")
			t.kneel(179, "zhang_mazi", true, "crouch")
			t.burst(184, "zhang_mazi", "dust")
			t.kneel(548, "zhang_mazi", false)
			t.emote(549, "zhang_mazi", "💢")
			t.ready_pose(574, "zhang_mazi")
			t.attack(645, "zhang_mazi", "center", "slash_arc", 349, "red")
			t.hold(957)
		"T1_S05.THREAT.0":
			t.attack(0, "zhao_yun", "zhang_mazi", "spear_thrust", 462, "ice")
			t.spark(150, "zhang_mazi")
			t.add(150, "prop", "zhang_mazi", {"kind": "disarm"})
			t.shake(151, "medium")
			t.freeze(152)
			for id in ["zhang_mazi", "cs_thief_1", "cs_thief_2"]:
				t.kneel(340, id)
			t.hold(567)
		"T1_S05.CONFESSION.0":
			t.kneel(0, "zhang_mazi")
			t.emote(32, "zhang_mazi", "💦")


static func _parry(t: Timeline) -> void:
	t.emote(0, "c_3", "💢")
	t.face(12, "c_3", "zhao_yun")
	t.add(30, "ambience", "", {"kind": "petals", "durationMs": 1267})
	t.attack(198, "c_4", "parry", "arrow_volley", 770, "white", {"deflect": true})
	# 箭在飞行进度 60% 到达交点，双侠抢先 78 毫秒落位。碰撞、停帧与变向用同一刻度。
	t.dash(300, "player", "hero_guard", 282, 52)
	t.dash(334, "su_qingyi", "sister_guard", 248, 43)
	t.attack(573, "player", "parry", "slash_arc", 364, "white", {"tiles": 0.10})
	t.attack(584, "su_qingyi", "parry", "slash_arc", 362, "jade", {"tiles": 0.10})
	t.spark(660, "parry", "gold")
	t.sound(660, "SFX_CLASH")
	t.flash(660, "white", 0.42)
	t.shake(660, "medium")
	t.freeze(660, 90)
	t.hold(1025)
