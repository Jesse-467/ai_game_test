extends RefCounted
## 序章分镜。台本标识与拍号是唯一定位依据，台词文字可独立润色。

const Timeline = preload("res://direction/timeline.gd")


static func record(t: Timeline, beat: Dictionary) -> void:
	match beat.stage_key:
		"T0_S01.LETTER.0":
			t.pan(0, "center", 510)
			t.zoom(0, 1.09, 490)
			t.face(0, "su_qingyi", "player")
		"T0_S01.LETTER_REPLY.1":
			t.emote(30, "su_qingyi", "!")
			t.face(85, "su_qingyi", "player")
			t.shake(115)
			t.hold(240)
		"T0_S02.CHEST.0":
			t.emote(0, "su_qingyi", "💡")
			t.spark(45, "center")
		"T0_S02.CHEST.1":
			t.add(0, "gesture", "player", {"frame": 2, "durationMs": 760})
			t.add(0, "prop", "center", {"kind": "paper", "target": "player", "durationMs": 690})
			t.hold(470)
		"T0_S02.CHEST.2":
			t.emote(0, "su_qingyi", "💦")
			t.dash(0, "su_qingyi", "center", 197, 4)
			t.add(17, "prop", "player", {"kind": "paper", "target": "center", "durationMs": 243})
			t.add(173, "gesture", "su_qingyi", {"frame": 1, "durationMs": 235})
			t.shake(185)
			t.hold(405)
		"T0_S02.HORSE.0":
			_thieves(t)
		"T0_S02.HORSE.1":
			t.step(0, "player", 0.8)
			t.ready_pose(105, "player")
			t.shake(133, "medium")
			t.hold(345)
		"T0_S03.DAOIST.0":
			t.emote(0, "daoist_wanderer", "🍺")
		"T0_S03.DAOIST.3":
			t.hop(32, "daoist_wanderer")
			t.shake(160)
			t.hold(245)
		"T0_S04.AMBUSH.0", "T0_S04.AMBUSH_EXPOSED.0", "T0_S04.AMBUSH_REJECTED.0", "T0_S04.AMBUSH_DIRECT.0":
			_ambush(t, beat.scene_part)
		"T0_S04.AMBUSH_EXPOSED.1":
			t.ready_pose(20, "player")
			t.flash(79, "white")
			t.shake(81, "medium")
			for enemy in ["ambush_scout", "e_bandit_1", "e_scout_2"]:
				t.emote(166, enemy, "💦")
				t.step(205, enemy, -0.5)
			t.hold(445)
		"T0_S04.PEASANT.0":
			t.pan(0, "center", 382)
			t.add(0, "prop", "e_scout_2", {"kind": "drop"})
			t.kneel(134, "e_scout_2")
			t.burst(162, "e_scout_2", "snow")
			t.shake(163)
			t.emote(177, "e_scout_2", "💦")
			t.hold(390)
		"T0_S05.SHI_ARRIVAL.0":
			t.kneel(0, "e_scout_2")
		"T0_S05.SHI_ARRIVAL.1":
			t.pan(0, "center", 492, Vector2(30, -47))
			t.add(0, "ambience", "", {"kind": "blizzard"})
			t.dash(87, "shi_a", "landing", 385, 13, 60)
			t.burst(463, "landing", "snow", 715)
			t.shake(472)
			t.sound(474, "SFX_FOOTSTEP_SNOW")
			t.emote(492, "player", "!")
			t.hold(664)
		"T0_S06.XUANFU.0":
			_thunder(t)
		"T0_S06.XUANFU.1":
			t.step(12, "shi_a", 1.0, 195)
			t.ready_pose(175, "shi_a")
			t.attack(210, "shi_a", "bolt", "slash_arc", 310, "ice")
			t.spark(354, "bolt", "white")
			t.flash(354, "white")
			t.sound(354, "SFX_CLASH")
			t.freeze(354)
			t.hold(551)


static func _thieves(t: Timeline) -> void:
	t.pan(0, "center", 372)
	for id in ["horse_thief_1", "horse_thief_2"]:
		t.emote(0, id, "!")
		t.face(0, id, "player")
		t.hop(50, id, 8)
		t.step(54, id, -0.5, 165)
	t.add(115, "toggle", "", {"key": "rein", "enabled": false})
	t.ready_pose(345, "horse_thief_1")
	t.shake(410)
	t.hold(522)


static func _ambush(t: Timeline, part: String) -> void:
	t.pan(0, "center", 450, Vector2(36, 0))
	t.add(0, "ambience", "", {"kind": "blizzard", "durationMs": 1510})
	t.sound(0, "SFX_WIND")
	var enemies := ["ambush_scout", "e_bandit_1", "e_scout_2"]
	var slots := ["captain", "left", "right"]
	for index in range(3):
		var at := 55 + index * 38
		t.dash(at, enemies[index], slots[index], 222, 13)
		t.face(at + 225, enemies[index], "player")
		t.ready_pose(at + 226, enemies[index])
		t.emote(at + 233, enemies[index], "!")
	if part == "AMBUSH":
		t.add(465, "ambience", "", {"kind": "poison", "durationMs": 831})
		t.add(470, "camera_sway")
		t.emote(471, "player", "mist")
		t.emote(471, "su_qingyi", "mist")
		t.flash(474, "purple", 0.39)
		t.shake(475, "medium")
		t.step(541, "ambush_scout", 0.85)
		t.formation(701, enemies, "red")
		t.hold(848)
	elif part == "AMBUSH_REJECTED" or part == "AMBUSH_DIRECT":
		t.formation(469, enemies, "gold")
		t.hold(628)
	else:
		t.hold(493)


static func _thunder(t: Timeline) -> void:
	t.pan(0, "zhen", 492)
	t.add(0, "ambience", "", {"kind": "blizzard", "durationMs": 1420})
	t.sound(0, "SFX_WIND")
	t.flash(230, "purple", 0.33)
	t.ready_pose(377, "e_boss_xuanfu", "purple")
	var foes := ["e_guard_front", "e_elite_top", "e_elite_bot"]
	for id in foes:
		t.step(404, id, 0.48)
	t.formation(589, foes, "gold")
	t.shake(600, "medium")
	t.attack(692, "e_boss_xuanfu", "bolt", "thunder_pillar", 503, "purple")
	t.shake(797, "heavy")
	t.flash(797, "purple")
	t.burst(799, "rock", "stone")
	t.show_actor(801, "rock", false)
	t.hold(1072)
