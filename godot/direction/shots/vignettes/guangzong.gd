extends "res://direction/shots/vignettes/acting.gd"
## 广宗与宛城 · 公堂、护民与旧约。

static func record(t: Timeline, key: String, actors: Array[String]) -> void:
	match key:
		"T3_LU.0":
			_approach(t, DIAN, LU, 0.75, 1.4, 255)
			_approach(t, ZHAO, LU, 0.52, 1.55, 250, 34)
		"T3_LU.1":
			t.face(0, LU, DIAN)
			for witness: String in [SU, MO, WU]:
				t.face(0, witness, LU)
			t.pan(0, LU, 400)
		"T3_LU.2":
			t.face(0, LU, PLAYER)
			_bow(t, PLAYER, LU)
			t.pan(0, "center", 430)
		"T3_LU.3":
			t.add(48, "prop", PLAYER, {"kind": "paper", "target": LU, "durationMs": 415})
		"T3_LU.4":
			t.kneel(0, PLAYER, false)
			t.face(0, LU, SU)
		"T3_LU.5":
			t.face(0, LU, PLAYER)
			_approach(t, PLAYER, LU, 0.48, 1.02, 290)
			t.face(46, SU, PLAYER)
			t.add(160, "prop", LU, {"kind": "scroll", "target": PLAYER, "durationMs": 417})
		"T3_SCRIBE.0":
			_exchange(t, "t3_scribe", PLAYER)
			t.add(82, "prop", "t3_scribe", {"kind": "paper", "target": PLAYER, "durationMs": 398})
		"T3_LAWSUIT.0":
			t.face(0, "t3_huangfu", "t3_envoy")
		"T3_REPLY_1.0", "T3_GENTRY.0":
			_approach(t, PLAYER, "t3_huangfu", 0.42, 1.28)
		"T3_REPLY_2.0":
			_approach(t, MO, "t3_envoy", 0.47, 1.3)
			t.face(35, "t3_huangfu", MO)
		"T3_REPLY_3.0":
			t.kneel(80, "t3_envoy", true, "crouch")
		"T3_REPLY_3.1":
			_bow(t, "t3_huangfu", PLAYER, 145)
			t.pan(25, "t3_huangfu", 405)
		"T3_FALL.0":
			t.face(0, ZHAO, ZHOU)
			t.face(0, ZHOU, "t3_wang_ku")
		"T3_FALL.1", "T3_WANG.0":
			t.face(0, PLAYER, "t3_wang_ku")
			_exchange(t, ZHOU, "t3_wang_ku")
		"T3_FALL.2":
			_approach(t, ZHOU, "t3_wang_ku", 0.52, 1.34, 275)
			t.add(35, "gesture", ZHOU, {"frame": 0, "durationMs": 325})
		"T3_FALL.3":
			t.face(0, PLAYER, ZHAO)
			t.face(0, ZHAO, PLAYER)
		"T3_WANG.1":
			_exchange(t, ZHOU, PLAYER)
		"T3_LIMITED.0":
			t.face(0, ZHAO, ZHOU)
			t.face(0, PLAYER, ZHAO)
		"T3_THANKS.0":
			_bow(t, "t3_zhang", PLAYER, 90)
			t.face(0, ZHOU, "t3_zhang")
		"T3_SWORN.0":
			_bow(t, ZHOU, PLAYER, 45)
			t.face(0, DIAN, ZHOU)
		"T3_SWORN.1":
			_approach(t, PLAYER, ZHOU, 0.54, 0.99, 375)
		"T3_SWORN.2":
			_approach(t, DIAN, ZHOU, 0.78, 1.01, 270)
			t.kneel(158, ZHOU, false)
			t.face(162, ZHOU, DIAN)
		"T3_FARE_ZHOU.0", "T3_DEPART_ZHOU.0":
			_bow(t, ZHOU, PLAYER)
			t.kneel(145, PLAYER)
		"T3_DEPART_ZHOU.1":
			t.pan(0, SU, 540)
		"T3_URGENT.0":
			_approach(t, "report_scout", PLAYER, 0.76, 1.09, 237)
			t.add(148, "prop", "report_scout", {"kind": "paper", "target": PLAYER, "durationMs": 360})
		"T3_WRESTLE.0":
			_exchange(t, ZHOU, DIAN)
			_approach(t, ZHOU, DIAN, 0.5)
		"T3_WRESTLE.1":
			t.hop(30, DIAN, 4)
		"T3_WRESTLE.2":
			t.face(0, ZHOU, MO)
			t.face(25, DIAN, MO)
		"T3_SUN.0":
			_exchange(t, SUN, PLAYER)
			t.face(30, ZHAO, SUN)
		"T3_SUN_GIFT.0":
			_bow(t, SUN, PLAYER)
			t.kneel(129, PLAYER)
		"T3_SCALE.0":
			t.face(0, ZHAO, SUN)
			t.add(18, "gesture", SUN, {"frame": 0, "durationMs": 398})
		"T3_VOW.1":
			_bow(t, ZHAO, PLAYER)
		"T3_VOW.2":
			t.kneel(0, ZHAO, false)
			t.face(0, PLAYER, MO)
		"T3_VOW.3":
			t.face(0, PLAYER, DIAN)
			if ZHOU in actors:
				_exchange(t, ZHOU, DIAN)
		"T3_VOW.4":
			t.face(0, PLAYER, SU)
			t.face(22, WU, SU)
			t.pan(40, "center", 500)
