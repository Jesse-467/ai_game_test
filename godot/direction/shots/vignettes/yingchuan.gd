extends "res://direction/shots/vignettes/acting.gd"
## 颍川 · 草营、书院、疫棚与雨夜。

static func record(t: Timeline, key: String, flags: Dictionary) -> void:
	match key:
		"T2_MEET_CAO.0":
			# 问姓名、听林昭作答时仍在鞍上。骑者的勒马和下马由舞台单独换帧。
			t.face(0, ZHAO, CAO)
			t.face(24, MO, CAO)
		"T2_MEET_CAO.1":
			_bow(t, PLAYER, CAO)
		"T2_MEET_CAO.2":
			t.kneel(0, PLAYER, false)
			t.face(0, SU, CAO)
			t.face(0, MO, CAO)
			t.pan(25, CAO, 370)
			t.hold(660)
		"T2_MEET_CAO.4":
			t.pan(0, "center", 320)
		"T2_BOCAI_AFTER.0":
			_exchange(t, CAO, PLAYER)
		"T2_BOCAI_AFTER.1":
			_bow(t, PLAYER, CAO)
		"T2_MAP_REQUEST.0":
			_exchange(t, CAO, PLAYER)
		"T2_MAP_RETURN.0":
			_bow(t, PLAYER, CAO)
		"T2_MAP_RETURN.1":
			t.kneel(0, PLAYER, false)
			_approach(t, CAO, PLAYER, 0.77, 0.94, 320)
		"T2_ACADEMY.0":
			t.show_actor(0, "t2_steward", false)
			_bow(t, PLAYER, XUN)
			t.add(55, "prop", PLAYER, {"kind": "paper", "target": XUN, "durationMs": 414})
		"T2_ACADEMY.1":
			t.kneel(0, PLAYER, false)
			_exchange(t, GUO, XUN)
			t.face(0, PLAYER, GUO)
		"T2_ACADEMY.2":
			t.show_actor(0, "t2_steward")
			_approach(t, "t2_steward", XUN, 0.86, 1.15, 238)
			t.face(12, XUN, "t2_steward")
			t.face(12, GUO, "t2_steward")
		"T2_ACADEMY.3":
			_exchange(t, GUO, PLAYER)
		"T2_EXAMINE_AMU.0":
			_exchange(t, PLAYER, AMU)
		"T2_WATCH_HAND.0":
			_approach(t, PLAYER, AMU, 0.32, 1.06, 238)
		"T2_EXAMINE_ZHOU.0":
			_exchange(t, PLAYER, "t2_zhou_sheng")
		"T2_EXAMINE_CHEN.0":
			_exchange(t, PLAYER, "t2_chen_bo")
		"T2_DUTY_BOOK.0":
			t.face(0, "t2_chen_bo", PLAYER)
			t.kneel(70, PLAYER, true, "crouch")
		"T2_ARCHIVE_ANSWER1.0":
			_exchange(t, GUO, AMU)
			t.face(0, PLAYER, GUO)
		"T2_ARCHIVE_ANSWER2.0":
			_approach(t, SU, AMU, 0.42, 1.24)
			t.face(0, AMU, SU)
		"T2_ARCHIVE_ANSWER3.0":
			_approach(t, PLAYER, AMU, 0.45, 1.08)
			t.face(25, XUN, AMU)
			t.face(57, AMU, PLAYER)
		"T2_CONCLAVE.0":
			t.face(0, GUO, XUN)
			t.face(0, SU, XUN)
		"T2_CONCLAVE.1", "T2_SHRINE_RIGHT.0":
			_exchange(t, PLAYER, GUO)
			t.face(0, XUN, GUO)
		"T2_SHRINE_WRONG.0":
			_exchange(t, PLAYER, XUN)
		"T2_TALK_XU.1", "T2_TALK_XU.2":
			_exchange(t, "xu_fu_t2", SU)
		"T2_TALK_XU.3":
			t.face(0, SU, PLAYER)
		"T2_MEET_DIAN.0":
			t.add(0, "gesture", DIAN, {"frame": 0, "durationMs": 350})
			t.face(35, MO, DIAN)
		"T2_MEET_DIAN.1":
			_approach(t, PLAYER, DIAN, 0.43, 1.22)
		"T2_OFFER_WINE.0", "T2_TOAST.0":
			_exchange(t, PLAYER, DIAN)
			t.face(0, MO, DIAN)
		"T2_GONG.0":
			t.face(0, DIAN, MO)
			t.face(0, ZHAO, MO)
		"T2_HUNTER.0":
			_approach(t, "t2_hunter", DIAN, 0.78, 1.1, 285)
			t.face(0, DIAN, "t2_hunter")
		"T2_HUNTER.1":
			_exchange(t, DIAN, PLAYER)
			t.face(0, ZHAO, DIAN)
		"T2_FARM.0":
			t.face(0, "xu_fu_t2", "t2_father")
			t.kneel(0, "t2_father", true, "crouch")
			t.kneel(38, "t2_mother", true, "crouch")
		"T2_FARM.1":
			t.face(0, PLAYER, "xu_fu_t2")
			t.pan(0, "xu_fu_t2", 320)
		"T2_FARM.2":
			t.pan(0, "center", 350)
			_approach(t, SU, "t2_mother", 0.75, 0.93)
			t.kneel(145, "t2_mother", false)
		"T2_PROTECTION.0":
			_approach(t, PLAYER, "t2_father", 0.46, 1.05)
		"T2_REFLECTION.0":
			_approach(t, PLAYER, "xu_fu_t2", 0.72, 0.93)
		"T2_PROTECTION.1", "T2_REFLECTION.1":
			_bow(t, "xu_fu_t2", PLAYER)
		"T2_ARM_WRESTLE.0":
			_exchange(t, MO, DIAN)
			_approach(t, DIAN, MO, 0.45, 0.97, 210)
			t.kneel(135, MO, true, "crouch")
		"T2_ARM_WRESTLE.1":
			t.hop(0, DIAN, 4)
			t.kneel(130, MO, false)
		"T2_JOIN_DIAN.1":
			_approach(t, DIAN, PLAYER, 0.52)
		"T2_JOIN_DIAN.2":
			_approach(t, PLAYER, DIAN, 0.58, 0.86)
		"T2_JOIN_DIAN.3":
			t.face(0, PLAYER, SU)
			t.face(0, DIAN, SU)
			t.pan(32, SU, 360)
		"T2_PLAGUE.0", "T2_HEALER.0":
			t.kneel(0, SU, true, "crouch")
			t.face(0, "t2_hua_tuo", WU)
		"T2_PLAGUE.1", "T2_HEALER.1":
			_exchange(t, PLAYER, "t2_hua_tuo")
			t.kneel(95, SU, false)
			if key == "T2_HEALER.1":
				for listener: String in [MO, ZHAO, DIAN]:
					t.face(30, listener, "t2_hua_tuo")
		"T2_PLAGUE.3":
			t.face(0, PLAYER, SU)
			t.pan(30, SU, 440)
		"T2_HERBS.0":
			_approach(t, "t2_hua_tuo", PLAYER, 0.42)
		"T2_HERBS.1":
			t.face(0, PLAYER, WU)
		"T2_HOARD.0":
			t.face(0, SU, DIAN)
			t.add(0, "gesture", DIAN, {"frame": 1, "durationMs": 286})
		"T2_HOARD.1":
			_exchange(t, DIAN, SU)
			t.face(32, PLAYER, SU)
		"T2_LEDGER.0":
			t.kneel(0, PLAYER, true, "crouch")
			t.face(0, MO, PLAYER)
		"T2_LEDGER.1":
			_approach(t, MO, PLAYER, 0.48, 1.12, 266)
			t.face(0, PLAYER, MO)
		"T2_LOAD_CART.0":
			_exchange(t, ZHAO, DIAN)
			t.face(0, PLAYER, DIAN)
		"T2_DRUG_RESTORED.0":
			_exchange(t, PLAYER, DIAN)
			t.face(0, ZHAO, DIAN)
		"T2_HEALER.2":
			_exchange(t, "t2_hua_tuo", WU)
		"T2_HEALER.3":
			_bow(t, WU, "t2_hua_tuo")
		"T2_DRAUGHT.0":
			_exchange(t, WU, SU)
		"T2_TONIC.0":
			_exchange(t, DIAN, ZHAO)
			t.add(38, "gesture", DIAN, {"frame": 0, "durationMs": 396})
		"T2_TONIC.1":
			_exchange(t, WU, SU)
			t.face(37, PLAYER, SU)
		"T2_SEIZE.0":
			t.kneel(0, PLAYER, true, "crouch")
		"T2_SEIZE.1":
			t.kneel(0, PLAYER, false)
			_exchange(t, MO, PLAYER)
		"T2_PARTING.0":
			_bow(t, PLAYER, "t2_xun_yu")
		"T2_PARTING.1":
			t.kneel(0, PLAYER, false)
			_exchange(t, PLAYER, "t2_guo_jia")
		"T2_PARTING.2":
			t.face(0, PLAYER, "xu_fu_t2")
			t.face(0, SU, "xu_fu_t2")
			_bow(t, "xu_fu_t2", PLAYER)
		_:
			_rain(t, key, flags)


static func _rain(t: Timeline, key: String, flags: Dictionary) -> void:
	match key:
		"T2_EAST_SHED.0":
			_approach(t, PLAYER, SU, 0.72, 1.28, 285)
		"T2_EAST_SHED.1":
			_approach(t, SU, PLAYER, 0.51, 0.84, 160)
			t.kneel(165, SU, true, "crouch")
		"T2_EAST_SHED.2":
			t.kneel(0, PLAYER, true, "crouch")
			t.pan(40, "center", 440)
		"T2_LAST_LETTER.0":
			t.kneel(0, SU, true, "crouch")
			t.kneel(88, PLAYER, true, "crouch")
		"T2_LAST_LETTER.1":
			t.face(0, PLAYER, SU)
		"T2_CONFESS.0":
			t.kneel(0, SU, true, "crouch")
			t.kneel(0, PLAYER, true, "crouch")
		"T2_CONFESS.1":
			t.kneel(0, PLAYER, false)
			_approach(t, PLAYER, SU, 0.42, 1.1, 480)
		"T2_CONFESS.2":
			t.pan(0, SU, 625)
		"T2_CONFESS.3":
			t.kneel(0, SU, false)
		"T2_CONFESS.4":
			_approach(t, SU, PLAYER, 0.35, 0.84, 425)
		"T2_CONFESS.5":
			t.pan(0, "center", 590)
		"T2_STEADY.0":
			# 回应由台本先行确认，不能在问句时替玩家作出手势。
			if flags.get("FLAG_T2_SHARED_OATH", false):
				_approach(t, PLAYER, SU, 0.62, 0.86, 400)
			else:
				_approach(t, PLAYER, SU, 0.43, 0.9, 430)
				t.face(94, SU, PLAYER)
		"T2_STEADY.1":
			_exchange(t, SU, PLAYER)
			t.pan(0, "center", 470)
