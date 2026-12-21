extends "res://direction/shots/vignettes/acting.gd"
## 洛阳 · 武馆、暗巷、法场与总坛。

static func record(t: Timeline, key: String) -> void:
	match key:
		"T4_SWORD_SCHOOL.0":
			_bow(t, PLAYER, "t4_wang_yue")
			t.face(20, SHI, "t4_wang_yue")
		"T4_SWORD_SCHOOL.1":
			t.kneel(0, PLAYER, false)
			t.add(36, "gesture", PLAYER, {"frame": 0, "durationMs": 430})
		"T4_SWORD_SCHOOL.2":
			_exchange(t, PLAYER, "t4_wang_yue")
		"T4_SWORD_SCHOOL.3":
			_exchange(t, SHI, PLAYER)
			_approach(t, SHI, PLAYER, 0.48, 1.35)
		"T4_DUEL_WON.0":
			_exchange(t, SHI, PLAYER)
			_bow(t, SHI, PLAYER)
			t.kneel(136, PLAYER)
		"T4_BANDAGE.0":
			t.kneel(0, XIAO, true, "crouch")
			_approach(t, SU, XIAO, 0.48, 1.1)
		"T4_TOGETHER.0":
			_exchange(t, XIAO, SU)
			t.kneel(0, SU, true, "crouch")
		"T4_TOGETHER.1":
			t.kneel(0, SU, false)
			t.face(25, XIAO, PLAYER)
		"T4_TOGETHER.2":
			_exchange(t, SHI, PLAYER)
		"T4_TOGETHER.3":
			t.face(0, SU, SHI)
		"T4_TOGETHER.4":
			t.face(0, SHI, XIAO)
		"T4_MUSIC.0":
			_bow(t, "t4_cai_yong", PLAYER)
		"T4_MUSIC.1":
			t.kneel(0, "t4_cai_yong", false)
			_bow(t, "t4_cai_girl", PLAYER)
		"T4_LETTER.0":
			_approach(t, "t4_letter", PLAYER, 0.45, 1.06, 245)
			t.add(130, "prop", "t4_letter", {"kind": "paper", "target": PLAYER, "durationMs": 350})
		"T4_LETTER.1":
			_exchange(t, PLAYER, SU)
		"T4_LETTER.2":
			_bow(t, PLAYER, "t4_letter")
		"T4_SENTENCE.0":
			_exchange(t, GUO, PLAYER)
		"T4_SENTENCE.1":
			t.face(0, GUO, XIAO)
			_exchange(t, XIAO, PLAYER)
		"T4_REVIEW_HINT.0":
			t.kneel(0, MAGISTRATE, true, "crouch")
			_exchange(t, SU, PLAYER)
		"T4_SEAL_REVIEW.0", "T4_GENTRY_REVIEW.0":
			_exchange(t, PLAYER, MAGISTRATE)
			t.kneel(0, MAGISTRATE, true, "crouch")
			if key == "T4_GENTRY_REVIEW.0":
				t.show_actor(0, XUN, false)
		"T4_SEAL_REVIEW.1":
			t.kneel(0, MAGISTRATE, false)
			t.face(0, SU, MAGISTRATE)
		"T4_GENTRY_REVIEW.1":
			t.show_actor(0, XUN)
			_approach(t, XUN, MAGISTRATE, 0.75, 1.22, 298)
			t.face(0, PLAYER, XUN)
			t.face(72, MAGISTRATE, XUN)
			t.add(160, "prop", XUN, {"kind": "paper", "target": MAGISTRATE, "durationMs": 402})
		"T4_CHOOSE.0", "T4_FORBEAR.0":
			# 劫场前的徐庶仍是待救的囚徒，不能在选择时就朝队伍走来。
			t.kneel(0, XU, true, "crouch")
			t.face(0, SU, XU)
			t.face(0, PLAYER, XU)
		"T4_CHOOSE.1":
			_exchange(t, PLAYER, SU)
		"T4_CHAIN.0":
			t.kneel(0, XU, true, "crouch")
			_approach(t, PLAYER, XU, 0.53, 0.98)
		"T4_XU_VOW.0":
			t.kneel(0, XU)
			t.face(0, SU, XU)
		"T4_XU_VOW.1":
			_exchange(t, PLAYER, XU)
			t.kneel(119, PLAYER)
		"T4_BEIHAI.0":
			_bow(t, ARCHER, PLAYER)
		"T4_COURSE.0":
			t.face(0, ARCHER, "t4_desk")
		"T4_COURSE.1":
			_exchange(t, ARCHER, PLAYER)
			t.face(0, "t4_desk", ARCHER)
		"T4_POST.0", "T4_SWITCH.0", "T4_CHECK_SEAL.0":
			# 只有剧情确认换章才改变案上文书。核对封缄及错选时不演成功动作。
			_exchange(t, XIAO, PLAYER)
			t.kneel(48, XIAO, true, "crouch")
		"T4_DISGUISE.0":
			_exchange(t, PLAYER, XIAO)
		"T4_ARCHER_VOW.0":
			_bow(t, ARCHER, PLAYER)
			t.kneel(144, PLAYER)
		"T4_APPROACH_PALACE.0":
			t.face(0, SHI, "t4_palace")
		"T4_APPROACH_PALACE.1":
			_exchange(t, PLAYER, SHI)
		"T4_COUP.0":
			t.face(0, XIAO, "t4_palace")
			_approach(t, "t4_palace", PLAYER, 0.5, 1.25, 210)
		"T4_COUP.1":
			_exchange(t, PLAYER, XIAO)
		"T4_FEIGONG.0":
			t.kneel(0, MO, true, "crouch")
			t.face(0, PLAYER, MO)
		"T4_NEEDLE_CASE.0", "T4_CLINIC_HINT.0":
			_exchange(t, SU, WU)
			t.face(0, PLAYER, SU if key == "T4_NEEDLE_CASE.0" else WU)
		"T4_DOCTOR_THANKS.0":
			_exchange(t, SU, WU)
			t.face(0, PLAYER, WU)
			t.face(0, "t4_physician", SU)
		"T4_DOCTOR_THANKS.1":
			# 医官正式开口后才托付，避免在问答阶段暴露回礼。
			_approach(t, "t4_physician", SU, 0.54, 1.05, 289)
			t.face(0, WU, "t4_physician")
			_bow(t, SU, "t4_physician", 128)
			t.spark(155, SU, "gold")
		"T4_MIASMA.0":
			_exchange(t, PLAYER, PEI)
			t.face(0, SHI, PEI)
			t.add(58, "ambience", "", {"kind": "mist", "durationMs": 1085})
			t.add(143, "actor_fade", PEI, {"durationMs": 475})
		"T4_MIASMA.1":
			t.show_actor(0, PEI, false)
			_approach(t, SHI, PLAYER, 0.65, 0.92, 239)
			t.face(0, PLAYER, SHI)
		"T4_SUNRISE.0":
			t.face(0, MO, PLAYER)
			t.face(0, XIAO, PLAYER)
		"T4_SUNRISE.1":
			_exchange(t, MO, PLAYER)
